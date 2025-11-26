import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/user_model.dart';
import 'package:mutemate/services/app_preferences.dart';

class AuthService {
  // Sign up new user
  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? username, // For children only
    String? childEmail, // Deprecated, use childUsername
    String? childUsername, // For parents only
    int? age,
  }) async {
    try {
      // For children, validate that username is available
      if (role == 'child' && username != null && username.isNotEmpty) {
        final isAvailable = await SupabaseService.isUsernameAvailable(username);
        if (!isAvailable) {
          return {
            'success': false,
            'message': 'This username is already taken. Please choose a different username.',
          };
        }
      }

      // For parents, child email is MANDATORY - validate it exists
      if (role == 'parent') {
        if (childEmail == null || childEmail.trim().isEmpty) {
          return {
            'success': false,
            'message': 'Child email is required. Please enter the email your child used to register.',
          };
        }
        
        try {
          final childExists = await SupabaseService.childEmailExists(childEmail.trim());
          if (!childExists) {
            return {
              'success': false,
              'message': 'Child email not found. Please ensure your child has already registered with this email address in Supabase.',
            };
          }
        } catch (e) {
          // If validation fails, don't allow registration
          print('❌ Error validating child email: $e');
          return {
            'success': false,
            'message': 'Unable to verify child email. Please check your connection and ensure your child is registered, then try again.',
          };
        }
      }

      final response = await SupabaseService.signUp(
        email: email,
        password: password,
        name: name,
        role: role,
        username: username,
        childEmail: childEmail,
        childUsername: childUsername,
      );

      // Verify user was created
      if (response.user == null) {
        return {
          'success': false,
          'message': 'Registration failed: User account was not created. Please try again.',
        };
      }

      // Verify profile was created in database
      await Future.delayed(const Duration(milliseconds: 500));
      final profile = await SupabaseService.getUserProfile(response.user!.id);
      if (profile == null) {
        return {
          'success': false,
          'message': 'Registration failed: User profile was not created in database. Please check your Supabase configuration and try again.',
        };
      }

      if (response.user != null) {
        // If parent signed up with child email, link them (but don't fail if this fails)
        if (role == 'parent' && childEmail != null && childEmail.isNotEmpty) {
          try {
            // Wait a moment for user profile to be fully created
            await Future.delayed(const Duration(milliseconds: 1000));
            
            final child = await SupabaseService.getChildByEmail(childEmail);
            if (child != null) {
              print('🔗 Linking parent ${response.user!.id} to child ${child.id}');
              await SupabaseService.linkParentToChild(
                response.user!.id,
                child.id,
              );
              print('✅ Successfully linked parent to child');
            } else {
              print('⚠️ Child not found for linking: $childEmail');
              print('   Parent can link child manually later.');
            }
          } catch (e) {
            // Log but don't fail signup if linking fails
            print('⚠️ Warning: Could not link parent to child: $e');
            print('   Parent signup succeeded, but linking failed.');
            print('   You can manually link them later or try again after signup.');
          }
        }

        // Save to local preferences for quick access
        await AppPreferences.saveUserName(name);
        await AppPreferences.saveUserRole(role);

        return {
          'success': true,
          'user': response.user,
          'message': 'Registration successful!',
        };
      } else {
        return {
          'success': false,
          'message': response.session == null
              ? 'Registration failed. Please try again.'
              : 'Registration successful but session not created.',
        };
      }
    } catch (e, stackTrace) {
      // Print full error for debugging
      print('❌ Sign up error: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('Stack trace: $stackTrace');
      
      // Try to get the actual error message from the exception
      String errorMessage = _getErrorMessage(e.toString());
      
      // If the error message is still generic, try to extract from exception properties
      if (errorMessage.contains('An unexpected error occurred') || 
          errorMessage.contains('Registration error')) {
        // Try to access exception message directly if it's a PostgrestException
        try {
          if (e.toString().contains('PostgrestException') || 
              e.toString().contains('PostgresException')) {
            // Extract message from Postgres error
            final msgMatch = RegExp(r'message[":\s]+"([^"]+)"').firstMatch(e.toString());
            if (msgMatch != null && msgMatch.group(1) != null) {
              errorMessage = msgMatch.group(1)!;
            }
          }
        } catch (_) {
          // Ignore errors in error extraction
        }
      }
      
      // If it's a database error, try to extract more details
      if (e.toString().contains('Database error') || 
          e.toString().contains('unexpected_failure') ||
          e.toString().contains('AuthRetryableFetchException')) {
        // Try to extract the actual error message from the exception
        final errorStr = e.toString();
        
        // Try multiple patterns to extract the error message
        String? extractedMessage;
        
        // Pattern 1: Look for JSON structure with message field
        var match1 = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(errorStr);
        if (match1 != null && match1.group(1) != null) {
          extractedMessage = match1.group(1);
        }
        
        // Pattern 2: Look for message: "text" format
        if (extractedMessage == null) {
          var match2 = RegExp(r'message["\s:]+"([^"]+)"').firstMatch(errorStr);
          if (match2 != null && match2.group(1) != null) {
            extractedMessage = match2.group(1);
          }
        }
        
        // Pattern 3: Look for message field in nested JSON
        if (extractedMessage == null) {
          var match3 = RegExp(r'message[":\s]+([^,}"]+)').firstMatch(errorStr);
          if (match3 != null && match3.group(1) != null) {
            final msg = match3.group(1)!.trim();
            if (msg.isNotEmpty && !msg.startsWith('{') && !msg.startsWith('[')) {
              extractedMessage = msg;
            }
          }
        }
        
        if (extractedMessage != null && extractedMessage.isNotEmpty && extractedMessage != '{') {
          errorMessage = 'Registration failed: $extractedMessage. '
              'Please ensure your child has registered with the email you entered.';
        } else {
          // Fallback to generic message
          errorMessage = 'Registration failed due to a database error. '
              'Please ensure:\n'
              '1. Your child has already registered with the email you entered\n'
              '2. The email matches exactly (case-sensitive)\n'
              '3. Your Supabase database is properly configured\n\n'
              'Check the browser console (F12) for more details.';
        }
      }
      
      return {
        'success': false,
        'message': errorMessage,
      };
    }
  }

  // Sign in existing user
  static Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
    String? username, // For children - if provided, will use username instead of email
  }) async {
    try {
      final response = await SupabaseService.signIn(
        email: email,
        password: password,
        username: username,
      );

      if (response.user != null) {
        // Get user profile
        final userProfile = await SupabaseService.getCurrentUserProfile();
        
        if (userProfile != null) {
          // Save to local preferences
          await AppPreferences.saveUserName(userProfile.name);
          await AppPreferences.saveUserRole(userProfile.role);
        }

        return {
          'success': true,
          'user': response.user,
          'userProfile': userProfile,
          'message': 'Login successful!',
        };
      } else {
        return {
          'success': false,
          'message': 'Invalid email or password.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': _getErrorMessage(e.toString()),
      };
    }
  }

  // Sign out
  static Future<void> signOut() async {
    await SupabaseService.signOut();
    await AppPreferences.clearAll();
  }

  // Get current user profile
  static Future<UserModel?> getCurrentUserProfile() async {
    return await SupabaseService.getCurrentUserProfile();
  }

  // Check if user is authenticated
  static bool get isAuthenticated => SupabaseService.isAuthenticated;

  // Get current user role
  static String? get currentUserRole => SupabaseService.currentUserRole;

  // Password reset
  static Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await SupabaseService.resetPassword(email);
      return {
        'success': true,
        'message': 'Password reset email sent! Check your inbox.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': _getErrorMessage(e.toString()),
      };
    }
  }

  // Helper to extract user-friendly error messages
  static String _getErrorMessage(String error) {
    final errorLower = error.toLowerCase();
    
    if (errorLower.contains('user already registered') || 
        errorLower.contains('already registered') ||
        errorLower.contains('email already')) {
      return 'This email is already registered. Please sign in instead.';
    } else if (errorLower.contains('invalid login credentials')) {
      return 'Invalid email or password. Please try again.';
    } else if (errorLower.contains('email not confirmed')) {
      return 'Please verify your email before signing in.';
    } else if (errorLower.contains('password') && errorLower.contains('6')) {
      return 'Password must be at least 6 characters.';
    } else if (errorLower.contains('email_address_invalid') ||
               (errorLower.contains('email') && errorLower.contains('invalid'))) {
      // For children, this shouldn't happen as we generate valid emails
      // But if it does, provide a helpful message
      return 'Email validation error. Please try a different username or contact support.';
    } else if (errorLower.contains('email')) {
      return 'Please enter a valid email address.';
    } else if (errorLower.contains('duplicate key') || 
               errorLower.contains('unique constraint')) {
      return 'This email is already registered. Please sign in instead.';
    } else if (errorLower.contains('foreign key') || 
               errorLower.contains('constraint')) {
      return 'Database constraint error. This might be due to missing required data. '
          'Please ensure all fields are filled correctly.';
    } else if (errorLower.contains('permission denied') ||
               errorLower.contains('row level security') ||
               errorLower.contains('rls')) {
      return 'Permission denied. This might be a database policy issue. '
          'Please contact support or try again later.';
    } else if (errorLower.contains('database error') ||
               errorLower.contains('unexpected_failure')) {
      // Try to extract the actual database error message
      final jsonMatch = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(error);
      if (jsonMatch != null && jsonMatch.group(1) != null) {
        return 'Database error: ${jsonMatch.group(1)}. Please check that your child is registered with the email you entered.';
      }
      return 'Database error occurred. Please ensure your child has registered with the email you entered, then try again.';
    } else {
      // Return the actual error for debugging, but make it user-friendly
      // Clean up the error message - remove JSON formatting if present
      String cleanError = error;
      final jsonMsgMatch = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(error);
      if (jsonMsgMatch != null && jsonMsgMatch.group(1) != null) {
        cleanError = jsonMsgMatch.group(1)!;
      } else {
        // Remove common JSON/error wrapper text
        cleanError = cleanError
            .replaceAll(RegExp(r'^.*?message[":\s]+'), '')
            .replaceAll(RegExp(r'[{}"]'), '')
            .trim();
      }
      
      final shortError = cleanError.length > 200 ? '${cleanError.substring(0, 200)}...' : cleanError;
      return 'Registration error: $shortError\n\nPlease ensure your child is registered with the email you entered.';
    }
  }
}

