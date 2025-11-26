import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mutemate/models/user_model.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  // Initialize Supabase
  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }

  // ============ AUTHENTICATION ============

  /// Sign up a new user
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
    required String role, // 'child', 'parent', or 'admin'
    String? username, // For children only
    String? childEmail, // For parents only (deprecated)
    String? childUsername, // For parents only
  }) async {
    // Validate email format before sending to Supabase
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    final trimmedEmail = email.trim();
    if (!emailRegex.hasMatch(trimmedEmail)) {
      throw Exception('Invalid email format. Please enter a valid email address (e.g., user@example.com).');
    }

    AuthResponse response;
    try {
      response = await client.auth.signUp(
        email: trimmedEmail.toLowerCase(), // Normalize email to lowercase
        password: password,
        data: {
          'name': name,
          'role': role,
          if (username != null) 'username': username,
          if (childEmail != null) 'child_email': childEmail,
          if (childUsername != null) 'child_username': childUsername,
        },
        emailRedirectTo: null, // Don't require email confirmation redirect
      );
    } catch (e) {
      // Check if it's an email validation error from Supabase
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('invalid email') || 
          errorStr.contains('email_address_invalid') ||
          (errorStr.contains('email') && errorStr.contains('invalid'))) {
        throw Exception('Invalid email address. Supabase rejected this email format. Please use a valid email address (e.g., user@example.com).');
      }
      rethrow;
    }

    // Verify auth user was created
    if (response.user == null) {
      throw Exception('Auth user creation failed. User object is null. This might be due to email confirmation requirements.');
    }

    final userId = response.user!.id;
    print('✅ Auth user created with ID: $userId');

    // CRITICAL: Wait for auth user to be fully committed to auth.users table
    // The foreign key constraint requires the user to exist in auth.users first
    // Wait longer and verify the auth user exists before creating profile
    print('⏳ Waiting for auth user to be committed to database...');
    await Future.delayed(const Duration(milliseconds: 2000));
    
    // Verify auth user exists by trying to get the session
    // This ensures the user is fully committed
    if (response.session == null) {
      print('⚠️ No session created, but user exists. This is normal for email confirmation required.');
    }

    // Check if profile exists (created by trigger)
    var profile = await getUserProfile(userId);
    
    // If profile doesn't exist, try to create it manually
    if (profile == null) {
      print('⚠️ Profile not created by trigger, attempting manual creation...');
      
      // CRITICAL: Ensure user is authenticated before trying to create profile
      // This is needed for RLS policies to work correctly
      if (response.session == null) {
        print('⚠️ No session - user may need email confirmation. Waiting for session...');
        // Try to sign in to get a session
        try {
          final signInResponse = await client.auth.signInWithPassword(
            email: trimmedEmail.toLowerCase(),
            password: password,
          );
          if (signInResponse.session != null) {
            print('✅ Session created after sign-in');
          }
        } catch (e) {
          print('⚠️ Could not create session: $e');
          // Continue anyway - the permissive RLS policy should allow it
        }
      }
      
      // Wait a bit more to ensure auth user is fully committed
      await Future.delayed(const Duration(milliseconds: 1500));
      
      try {
        await createUserProfile(
          userId: userId,
          email: trimmedEmail.toLowerCase(), // Use normalized email
          name: name,
          role: role,
          username: username,
          childEmail: childEmail,
          childUsername: childUsername,
        );
        
        // Verify it was created
        await Future.delayed(const Duration(milliseconds: 500));
        profile = await getUserProfile(userId);
        
        if (profile == null) {
          throw Exception('Profile creation failed: Profile still does not exist after manual creation attempt');
        } else {
          print('✅ User profile created successfully via manual creation');
        }
      } catch (e) {
        // Check if it's an RLS policy error
        if (e.toString().contains('row-level security') || 
            e.toString().contains('row level security') ||
            e.toString().contains('42501') ||
            e.toString().contains('RLS')) {
          print('❌ RLS policy error: $e');
          print('   This means the RLS policy is blocking profile creation.');
          print('   Please run fix_complete_authentication_system.sql in Supabase SQL Editor.');
          print('   The script will create the necessary INSERT policies.');
          throw Exception('RLS policy error: Cannot create user profile. Please run fix_complete_authentication_system.sql in Supabase SQL Editor to fix the RLS policies. Error: $e');
        }
        
        // Check if it's a foreign key constraint error
        if (e.toString().contains('foreign key constraint') || 
            e.toString().contains('users_id_fkey') ||
            e.toString().contains('23503')) {
          // Auth user might not be fully committed yet, wait and retry once
          print('⚠️ Foreign key constraint error - auth user may not be committed yet. Retrying...');
          await Future.delayed(const Duration(milliseconds: 2000));
          
          try {
            await createUserProfile(
              userId: userId,
              email: trimmedEmail.toLowerCase(), // Use normalized email
              name: name,
              role: role,
              username: username,
              childEmail: childEmail,
              childUsername: childUsername,
            );
            
            await Future.delayed(const Duration(milliseconds: 500));
            profile = await getUserProfile(userId);
            
            if (profile == null) {
              throw Exception('Profile creation failed after retry. The auth user may not exist in auth.users table. Please check your Supabase configuration.');
            } else {
              print('✅ User profile created successfully after retry');
            }
          } catch (retryError) {
            print('❌ CRITICAL: User profile could not be created after retry: $retryError');
            print('   User ID: $userId');
            print('   Email: $trimmedEmail');
            print('   Role: $role');
            
            // Check if it's an RLS error
            if (retryError.toString().contains('row-level security') || 
                retryError.toString().contains('42501')) {
              throw Exception('RLS policy error: Cannot create user profile. Please run fix_complete_authentication_system.sql in Supabase SQL Editor. Error: $retryError');
            }
            
            throw Exception('Failed to create user profile. Please check your Supabase configuration. Error: $retryError');
          }
        } else {
          // Log the full error
          print('❌ CRITICAL: User profile could not be created: $e');
          print('   User ID: $userId');
          print('   Email: $trimmedEmail');
          print('   Role: $role');
          
          // Re-throw the error so signup fails properly
          throw Exception('Failed to create user profile in database. Please check your Supabase configuration and RLS policies. Error: $e');
        }
      }
    } else {
      print('✅ User profile created successfully via trigger');
    }

    return response;
  }

  /// Sign in existing user
  /// For children, can use username instead of email
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
    String? username, // For children - if provided, will look up email
  }) async {
    String emailToUse = email;
    
    // If username is provided (for children), look up their email
    if (username != null && username.isNotEmpty) {
      try {
        final child = await getChildByUsername(username);
        if (child != null) {
          emailToUse = child.email;
          print('🔍 Found child email for username $username: $emailToUse');
        } else {
          throw Exception('Child with username $username not found');
        }
      } catch (e) {
        print('❌ Error looking up child by username: $e');
        throw Exception('Invalid username or password');
      }
    }
    
    return await client.auth.signInWithPassword(
      email: emailToUse,
      password: password,
    );
  }

  /// Sign out current user
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Get current user
  static User? get currentUser => client.auth.currentUser;

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Get current user's role
  static String? get currentUserRole => currentUser?.userMetadata?['role'] as String?;

  /// Password reset
  static Future<void> resetPassword(String email) async {
    await client.auth.resetPasswordForEmail(email);
  }

  // ============ USER PROFILE MANAGEMENT ============

  /// Create user profile in database
  static Future<void> createUserProfile({
    required String userId,
    required String email,
    required String name,
    required String role,
    String? username,
    String? childEmail,
    String? childUsername,
    int? age,
  }) async {
    // Declare insertData before try block so it's accessible in catch block
    Map<String, dynamic> insertData = {};
    
    try {
      // Check if profile already exists (might be created by trigger)
      final existing = await getUserProfile(userId);
      if (existing != null) {
        // Profile already exists, update it instead
        await client
            .from('users')
            .update({
              'name': name,
              'role': role,
              'age': age,
              if (username != null) 'username': username,
              if (childEmail != null) 'child_email': childEmail,
              if (childUsername != null) 'child_username': childUsername,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', userId);
        return;
      }

      // Create new profile - include all required fields and defaults
      insertData = <String, dynamic>{
        'id': userId,
        'email': email,
        'name': name,
        'role': role,
        'is_disabled': false, // Explicitly set default
        'preferences': {}, // Explicitly set default as empty JSON object
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      // Add optional fields only if they have values
      if (age != null) insertData['age'] = age;
      if (username != null && username.isNotEmpty) {
        insertData['username'] = username;
      }
      if (childEmail != null && childEmail.isNotEmpty) {
        insertData['child_email'] = childEmail;
      }
      if (childUsername != null && childUsername.isNotEmpty) {
        insertData['child_username'] = childUsername;
      }
      
      print('📝 Attempting to create user profile with data: $insertData');
      
      // Use authenticated client context for the insert
      final insertResponse = await client.from('users').insert(insertData).select().single();
      
      if (insertResponse != null) {
        print('✅ User profile created successfully for $role: $email');
        print('   Created profile: ${insertResponse['id']}');
      } else {
        throw Exception('Insert returned null - profile may not have been created');
      }
    } catch (e) {
      // insertData is now accessible here since it's declared before the try block
      // If it's a duplicate key error, profile was likely created by trigger
      if (e.toString().contains('duplicate key') || 
          e.toString().contains('unique constraint') ||
          e.toString().contains('duplicate key value')) {
        print('✅ Profile already exists (likely created by trigger)');
        // Verify it actually exists
        final existing = await getUserProfile(userId);
        if (existing != null) {
          return; // Profile exists, we're good
        } else {
          throw Exception('Duplicate key error but profile does not exist. This is a database inconsistency.');
        }
      }
      
      // Log the full error for debugging
      print('❌ Error creating user profile: $e');
      print('   Error type: ${e.runtimeType}');
      print('   User ID: $userId');
      print('   Role: $role');
      print('   Email: $email');
      print('   Age: $age');
      print('   Username: $username');
      print('   Child Email: $childEmail');
      print('   Child Username: $childUsername');
      print('   Insert data attempted: $insertData');
      
      // Check for specific constraint errors
      final errorStr = e.toString().toLowerCase();
      
      // Check if it's a NOT NULL constraint
      if (errorStr.contains('not null') || errorStr.contains('null value')) {
        // Try to extract which field is missing
        String? missingField;
        if (errorStr.contains('username')) missingField = 'username';
        else if (errorStr.contains('email')) missingField = 'email';
        else if (errorStr.contains('name')) missingField = 'name';
        else if (errorStr.contains('role')) missingField = 'role';
        
        throw Exception('Missing required field: ${missingField ?? 'unknown'}. Please ensure all required fields are provided. Error: $e');
      }
      
      // Check if it's a unique constraint (duplicate email/username)
      if (errorStr.contains('unique') || errorStr.contains('duplicate')) {
        String? duplicateField;
        if (errorStr.contains('email')) duplicateField = 'email';
        else if (errorStr.contains('username')) duplicateField = 'username';
        
        throw Exception('${duplicateField ?? 'Field'} already exists. Please use a different ${duplicateField ?? 'value'}. Error: $e');
      }
      
      // Check if it's an RLS policy error
      if (errorStr.contains('row level security') || 
          errorStr.contains('rls') ||
          errorStr.contains('permission denied') ||
          errorStr.contains('new row violates')) {
        print('⚠️ This is an RLS policy issue. The INSERT policy on users table must allow profile creation.');
        print('   Run the SQL script: fix_user_profile_creation.sql in your Supabase SQL Editor');
        throw Exception('RLS policy error: Cannot create user profile. Please ensure your Supabase RLS policies allow INSERT on the users table. Error: $e');
      }
      
      // Check if it's a foreign key constraint
      if (errorStr.contains('foreign key') || 
          errorStr.contains('references') ||
          errorStr.contains('users_id_fkey') ||
          errorStr.contains('23503')) {
        throw Exception('Foreign key constraint error: The user ID does not exist in auth.users table. This usually means:\n'
            '1. The auth user was not fully created/committed yet (timing issue)\n'
            '2. Email confirmation is required and email is not confirmed\n'
            '3. The Supabase auth configuration has an issue\n\n'
            'Error: $e');
      }
      
      // Check if it's a check constraint (role validation)
      if (errorStr.contains('check constraint') || errorStr.contains('violates check')) {
        throw Exception('Invalid role value. Role must be one of: child, parent, admin. Error: $e');
      }
      
      // Re-throw with more context
      throw Exception('Failed to create user profile. Please check the error details above. Error: $e');
    }
  }

  /// Get user profile by ID
  static Future<UserModel?> getUserProfile(String userId) async {
    try {
      final data = await client
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data == null) {
        print('⚠️ getUserProfile: No profile found for user ID: $userId');
        return null;
      }

      return UserModel.fromJson(data);
    } catch (e) {
      print('❌ Error getting user profile for $userId: $e');
      // Check if it's an RLS issue
      if (e.toString().contains('row level security') || 
          e.toString().contains('RLS') ||
          e.toString().contains('permission denied')) {
        print('⚠️ RLS policy may be blocking profile read. Check SELECT policies on users table.');
      }
      return null;
    }
  }

  /// Get current user's profile
  static Future<UserModel?> getCurrentUserProfile() async {
    if (currentUser == null) return null;
    return await getUserProfile(currentUser!.id);
  }

  /// Update user profile
  static Future<void> updateUserProfile({
    String? name,
    int? age,
    Map<String, dynamic>? preferences,
  }) async {
    if (currentUser == null) return;

    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (name != null) updates['name'] = name;
    if (age != null) updates['age'] = age;
    if (preferences != null) updates['preferences'] = preferences;

    await client
        .from('users')
        .update(updates)
        .eq('id', currentUser!.id);
  }

  // ============ ADMIN FUNCTIONS ============

  /// Get all users (Admin only)
  static Future<List<UserModel>> getAllUsers() async {
    try {
      final data = await client
          .from('users')
          .select()
          .order('created_at', ascending: false);

      return (data as List)
          .map((json) => UserModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get users by role
  static Future<List<UserModel>> getUsersByRole(String role) async {
    try {
      final data = await client
          .from('users')
          .select()
          .eq('role', role)
          .order('created_at', ascending: false);

      return (data as List)
          .map((json) => UserModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Disable/Enable user (Admin only)
  static Future<void> toggleUserStatus(String userId, bool isDisabled) async {
    await client
        .from('users')
        .update({
          'is_disabled': isDisabled,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  /// Delete user (Admin only)
  static Future<void> deleteUser(String userId) async {
    await client
        .from('users')
        .delete()
        .eq('id', userId);
  }

  // ============ CHILD USERNAME FUNCTIONS ============

  /// Check if username is available (for children)
  /// Returns true if username is available, false if taken
  static Future<bool> isUsernameAvailable(String username) async {
    try {
      final trimmedUsername = username.trim().toLowerCase();
      
      print('🔍 Checking username availability: $trimmedUsername');
      
      // Check if username exists (case-insensitive)
      final data = await client
          .from('users')
          .select('id')
          .eq('role', 'child')
          .ilike('username', trimmedUsername)
          .maybeSingle();
      
      final isAvailable = data == null;
      print('${isAvailable ? "✅" : "❌"} Username available: $isAvailable');
      
      return isAvailable;
    } catch (e) {
      print('❌ Error checking username availability: $e');
      return false; // On error, assume not available to be safe
    }
  }

  /// Get child profile by username (for parents)
  /// Note: This should work even for unauthenticated users (during signup)
  static Future<UserModel?> getChildByUsername(String childUsername) async {
    try {
      final trimmedUsername = childUsername.trim().toLowerCase();
      
      print('🔍 Checking for child username: $trimmedUsername');
      
      // Simple direct query - RLS policy should allow this for children
      try {
        // Try with case-insensitive username match
        final data = await client
            .from('users')
            .select()
            .eq('role', 'child')
            .ilike('username', trimmedUsername)
            .maybeSingle();
        
        if (data != null) {
          print('✅ Found child with username: ${data['name']}');
          return UserModel.fromJson(data);
        }
        
        print('❌ No matching child found with username: $trimmedUsername');
        return null;
      } catch (e) {
        print('❌ Error in getChildByUsername: $e');
        return null;
      }
    } catch (e) {
      print('❌ Error in getChildByUsername (outer): $e');
      return null;
    }
  }

  // ============ PARENT FUNCTIONS ============

  /// Get child profile by email (for parents) - DEPRECATED, use getChildByUsername
  /// Note: This should work even for unauthenticated users (during signup)
  @Deprecated('Use getChildByUsername instead')
  static Future<UserModel?> getChildByEmail(String childEmail) async {
    try {
      final trimmedEmail = childEmail.trim();
      final normalizedEmail = trimmedEmail.toLowerCase();
      
      print('🔍 Checking for child email: $trimmedEmail (normalized: $normalizedEmail)');
      
      // Simple direct query - RLS policy should allow this for children
      try {
        // Try with exact email match first
        var data = await client
            .from('users')
            .select()
            .eq('role', 'child')
            .eq('email', trimmedEmail)
            .maybeSingle();
        
        // If not found, try case-insensitive search
        if (data == null) {
          final allChildren = await client
              .from('users')
              .select()
              .eq('role', 'child')
              .limit(1000); // Reasonable limit
          
          if (allChildren != null && allChildren is List) {
            for (var child in allChildren) {
              final childEmailFromDb = (child['email'] as String? ?? '').trim().toLowerCase();
              if (childEmailFromDb == normalizedEmail) {
                data = child;
                break;
              }
            }
          }
        }
        
        if (data != null) {
          print('✅ Found child: ${data['name']} (${data['email']})');
          return UserModel.fromJson(data);
        }
        
        print('❌ No matching child found for email: $trimmedEmail');
        return null;
      } catch (e) {
        print('❌ Error in getChildByEmail: $e');
        return null;
      }
    } catch (e) {
      print('❌ Error in getChildByEmail (outer): $e');
      return null;
    }
  }

  /// Check if child username exists and is registered
  /// This needs to work for unauthenticated users (during parent signup)
  static Future<bool> childUsernameExists(String childUsername) async {
    try {
      print('🔍 childUsernameExists called with: $childUsername');
      
      // Normalize username (trim whitespace, convert to lowercase)
      final normalizedUsername = childUsername.trim().toLowerCase();
      print('👤 Normalized username: $normalizedUsername');
      
      // Try to get child - this should work even without auth (if RLS policy is set)
      final child = await getChildByUsername(childUsername.trim());
      
      final exists = child != null;
      print('${exists ? "✅" : "❌"} Child username exists: $exists');
      
      return exists;
    } catch (e) {
      print('❌ Error checking child username exists: $e');
      return false;
    }
  }

  /// Check if child email exists and is registered - DEPRECATED
  /// This needs to work for unauthenticated users (during parent signup)
  @Deprecated('Use childUsernameExists instead')
  static Future<bool> childEmailExists(String childEmail) async {
    try {
      print('🔍 childEmailExists called with: $childEmail');
      
      // Normalize email (trim whitespace, convert to lowercase)
      final normalizedEmail = childEmail.trim().toLowerCase();
      print('📧 Normalized email: $normalizedEmail');
      
      // Try to get child - this should work even without auth (if RLS policy is set)
      final child = await getChildByEmail(childEmail.trim());
      
      final exists = child != null;
      print('${exists ? "✅" : "❌"} Child email exists: $exists');
      
      return exists;
    } catch (e) {
      print('❌ Error checking child email exists: $e');
      return false;
    }
  }

  /// Link parent to child
  static Future<void> linkParentToChild(String parentId, String childId) async {
    try {
      print('🔗 Creating link: parent=$parentId, child=$childId');
      
      // Check if link already exists
      try {
        final existing = await client
            .from('parent_child_links')
            .select()
            .eq('parent_id', parentId)
            .eq('child_id', childId)
            .maybeSingle();
        
        if (existing != null) {
          print('ℹ️ Link already exists, skipping');
          return;
        }
      } catch (e) {
        // If check fails, continue with insert
        print('⚠️ Could not check existing link: $e');
      }
      
      // Create the link
      await client.from('parent_child_links').insert({
        'parent_id': parentId,
        'child_id': childId,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      print('✅ Successfully created parent-child link');
    } catch (e) {
      print('❌ Error linking parent to child: $e');
      rethrow;
    }
  }

  /// Get children for a parent
  static Future<List<UserModel>> getChildrenForParent(String parentId) async {
    try {
      final data = await client
          .from('parent_child_links')
          .select('''
            child_id,
            users!parent_child_links_child_id_fkey(*)
          ''')
          .eq('parent_id', parentId);

      final links = data as List;
      return links
          .map((link) => UserModel.fromJson(link['users'] as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }
}


