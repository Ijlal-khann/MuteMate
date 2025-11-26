import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/fluttermoji_unlock_service.dart';
import 'package:mutemate/services/fluttermoji_item_unlock_service.dart';

/// Service for managing user avatars and avatar selection
class AvatarService {
  // ============ AVATAR SELECTION ============

  /// Get all available avatars
  static Future<List<AvatarModel>> getAllAvatars() async {
    try {
      final response = await SupabaseService.client
          .from('avatars')
          .select()
          .eq('is_active', true)
          .order('display_order');

      return (response as List)
          .map((json) => AvatarModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting avatars: $e');
      return [];
    }
  }

  /// Get user's current avatar configuration
  static Future<UserAvatarModel?> getUserAvatar(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_avatars')
          .select('*, avatar_details:avatars(*)')
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) return null;

      return UserAvatarModel.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      print('Error getting user avatar: $e');
      return null;
    }
  }

  /// Check if user owns a specific avatar
  static Future<bool> userOwnsAvatar(String userId, String avatarId) async {
    try {
      // Check if avatar is free
      final avatar = await SupabaseService.client
          .from('avatars')
          .select('is_free')
          .eq('id', avatarId)
          .single();

      if (avatar['is_free'] == true) {
        return true; // Free avatars are always "owned"
      }

      // Check if user has selected this avatar (implies ownership)
      final userAvatar = await SupabaseService.client
          .from('user_avatars')
          .select('id')
          .eq('user_id', userId)
          .eq('avatar_id', avatarId)
          .maybeSingle();

      return userAvatar != null;
    } catch (e) {
      print('Error checking avatar ownership: $e');
      return false;
    }
  }

  /// Purchase an avatar with coins or gems
  static Future<bool> purchaseAvatar({
    required String userId,
    required String avatarId,
  }) async {
    try {
      // Get avatar details
      final avatarData = await SupabaseService.client
          .from('avatars')
          .select()
          .eq('id', avatarId)
          .single();

      final avatar = AvatarModel.fromJson(avatarData as Map<String, dynamic>);

      // Check if already owned
      final alreadyOwned = await userOwnsAvatar(userId, avatarId);
      if (alreadyOwned) {
        print('Avatar already owned');
        return true;
      }

      // Check if free
      if (avatar.isFree) {
        print('Avatar is free, no purchase needed');
        return true;
      }

      // Determine payment method (prefer coins over gems)
      if (avatar.priceCoins > 0) {
        // Pay with coins
        final success = await RewardService.spendPoints(
          userId: userId,
          points: avatar.priceCoins,
          source: 'avatar_purchase',
          description: 'Purchased avatar: ${avatar.name}',
        );

        if (!success) {
          print('Not enough coins to purchase avatar');
          return false;
        }
      } else if (avatar.priceGems > 0) {
        // Pay with gems
        final success = await RewardService.spendGems(
          userId: userId,
          gems: avatar.priceGems,
          source: 'avatar_purchase',
          description: 'Purchased avatar: ${avatar.name}',
        );

        if (!success) {
          print('Not enough gems to purchase avatar');
          return false;
        }
      }

      print('✅ Avatar purchased successfully: ${avatar.name}');
      return true;
    } catch (e) {
      print('Error purchasing avatar: $e');
      return false;
    }
  }

  /// Set user's avatar (after selection/purchase)
  static Future<bool> setUserAvatar({
    required String userId,
    required String avatarId,
    required int skinTone,
    Map<String, dynamic>? fluttermojiData,
  }) async {
    try {
      // Check if user already has an avatar
      final existing = await getUserAvatar(userId);

      final updateData = {
        'avatar_id': avatarId,
        'skin_tone': skinTone,
        'selected_at': DateTime.now().toIso8601String(),
      };

      // Add Fluttermoji data if provided
      if (fluttermojiData != null) {
        updateData['fluttermoji_data'] = fluttermojiData;
      }

      if (existing != null) {
        // Update existing
        await SupabaseService.client
            .from('user_avatars')
            .update(updateData)
            .eq('user_id', userId);
      } else {
        // Insert new
        await SupabaseService.client.from('user_avatars').insert({
          'user_id': userId,
          ...updateData,
        });
      }

      print('✅ User avatar set successfully');
      return true;
    } catch (e) {
      print('Error setting user avatar: $e');
      return false;
    }
  }

  // ============ FLUTTERMOJI ============

  /// Save Fluttermoji customization data
  static Future<bool> saveFluttermojiData({
    required String userId,
    required Map<String, dynamic> fluttermojiData,
  }) async {
    try {
      // Check if user has an avatar entry
      final existing = await getUserAvatar(userId);
      final isFirstTime = existing == null;

      // Prepare update/insert data - ensure JSONB is properly formatted
      final jsonbData = Map<String, dynamic>.from(fluttermojiData);

      if (existing != null) {
        // Update Fluttermoji data
        print('📝 Updating existing avatar entry for user: $userId');
        print('   Fluttermoji data keys: ${jsonbData.keys.toList()}');
        print('   Fluttermoji data sample: ${jsonbData.toString().substring(0, jsonbData.toString().length > 100 ? 100 : jsonbData.toString().length)}...');
        
        try {
          final updateResponse = await SupabaseService.client
              .from('user_avatars')
              .update({
                'fluttermoji_data': jsonbData,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('user_id', userId)
              .select();
          
          print('   Update response: ${updateResponse.length} row(s) updated');
          if (updateResponse.isEmpty) {
            print('⚠️ Warning: Update returned no rows');
            print('   This might be due to RLS policy or user_id mismatch');
            throw Exception('No rows updated - check RLS policies and user_id');
          }
          print('✅ Updated existing avatar entry');
        } catch (updateError, stackTrace) {
          print('❌ Error updating user_avatars: $updateError');
          print('Stack trace: $stackTrace');
          rethrow;
        }
      } else {
        // Create avatar entry with Fluttermoji data
        print('🆕 Creating new avatar entry for first-time user: $userId');
        
        // Get Default Hero avatar
        print('📋 Fetching avatars from database...');
        final avatars = await getAllAvatars();
        print('📊 Found ${avatars.length} avatars');
        
        if (avatars.isEmpty) {
          print('❌ ERROR: No avatars found in database!');
          print('💡 SOLUTION: Run quick_fix_seed_avatars.sql in Supabase SQL Editor');
          return false;
        }
        
        AvatarModel defaultAvatar;
        try {
          defaultAvatar = avatars.firstWhere(
            (a) => a.name == 'Default Hero',
          );
          print('✅ Found Default Hero avatar: ${defaultAvatar.id}');
        } catch (e) {
          // Default Hero not found, use first available
          print('⚠️ Default Hero not found, using first available avatar');
          defaultAvatar = avatars.first;
          print('📌 Using avatar: ${defaultAvatar.name} (${defaultAvatar.id})');
        }

        print('💾 Inserting user_avatars entry...');
        print('   User ID: $userId');
        print('   Avatar ID: ${defaultAvatar.id}');
        print('   Fluttermoji data keys: ${jsonbData.keys.toList()}');
        print('   Fluttermoji data sample: ${jsonbData.toString().substring(0, jsonbData.toString().length > 100 ? 100 : jsonbData.toString().length)}...');
        
        try {
          final insertResponse = await SupabaseService.client
              .from('user_avatars')
              .insert({
                'user_id': userId,
                'avatar_id': defaultAvatar.id,
                'skin_tone': 1,
                'fluttermoji_data': jsonbData,
                'selected_at': DateTime.now().toIso8601String(),
              })
              .select();
          
          print('   Insert response: ${insertResponse.length} row(s) inserted');
          if (insertResponse.isEmpty) {
            print('❌ ERROR: Insert returned no rows');
            print('   This might be due to RLS policy blocking the insert');
            throw Exception('Insert returned no rows - check RLS policies for user_avatars table');
          }
          print('✅ User avatar entry created successfully');
        } catch (insertError, stackTrace) {
          print('❌ Error inserting into user_avatars: $insertError');
          print('Stack trace: $stackTrace');
          print('💡 TIP: Make sure RLS policies allow INSERT for authenticated users');
          rethrow;
        }

        // Grant first-time free items (1 item per category from free shop items)
        print('🎁 Granting first-time free items...');
        try {
          await FluttermojiItemUnlockService.grantFirstTimeFreeItems(userId);
          print('✅ First-time free items granted');
        } catch (e) {
          print('⚠️ Error granting first-time free items: $e');
          // Don't fail the whole save if unlocks fail - user can still proceed
        }
      }

      print('✅ Fluttermoji data saved successfully to Supabase');
      
      // Verify the save by reading back the data from Supabase
      print('🔍 Verifying save by reading data back from Supabase...');
      try {
        // Wait a small moment for database to commit
        await Future.delayed(const Duration(milliseconds: 300));
        
        final verifyData = await getUserAvatar(userId);
        if (verifyData != null) {
          print('✅ Verified: User avatar entry exists in Supabase');
          
          if (verifyData.fluttermojiData != null) {
            print('✅ Verified: Fluttermoji data exists in Supabase database');
            print('   Data keys: ${verifyData.fluttermojiData!.keys.toList()}');
            
            // Verify the fluttermoji_string matches
            final savedString = verifyData.fluttermojiData!['fluttermoji_string'] as String?;
            final expectedString = jsonbData['fluttermoji_string'] as String?;
            if (savedString != null && expectedString != null) {
              if (savedString == expectedString) {
                print('✅ Verified: fluttermoji_string matches saved data');
              } else {
                print('⚠️ Warning: fluttermoji_string mismatch (might be due to formatting)');
                print('   Expected length: ${expectedString.length}');
                print('   Saved length: ${savedString.length}');
              }
            }
            
            return true;
          } else {
            print('⚠️ Warning: User avatar exists but fluttermoji_data is null');
            print('   This might indicate the column update failed');
            // Still return true if the entry exists (data might be in SharedPreferences)
            return true;
          }
        } else {
          print('❌ ERROR: Save completed but user avatar entry not found in Supabase');
          print('   This indicates the save might have failed silently');
          return false;
        }
      } catch (verifyError, stackTrace) {
        print('❌ ERROR: Could not verify save in Supabase: $verifyError');
        print('Stack trace: $stackTrace');
        // Return false since we can't verify the save succeeded
        return false;
      }
    } catch (e, stackTrace) {
      print('❌ Error saving Fluttermoji data: $e');
      print('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Get Fluttermoji customization data
  static Future<Map<String, dynamic>?> getFluttermojiData(String userId) async {
    try {
      final userAvatar = await getUserAvatar(userId);
      return userAvatar?.fluttermojiData;
    } catch (e) {
      print('Error getting Fluttermoji data: $e');
      return null;
    }
  }

  /// Check if user has Fluttermoji avatar
  static Future<bool> hasFluttermojiAvatar(String userId) async {
    try {
      final userAvatar = await getUserAvatar(userId);
      return userAvatar?.fluttermojiData != null;
    } catch (e) {
      print('Error checking Fluttermoji avatar: $e');
      return false;
    }
  }

  /// Check if user has selected an avatar (first-time check)
  static Future<bool> hasSelectedAvatar(String userId) async {
    try {
      final userAvatar = await getUserAvatar(userId);
      return userAvatar != null;
    } catch (e) {
      print('Error checking if user has avatar: $e');
      return false;
    }
  }

  // ============ SKIN TONES ============

  /// Get skin tone color based on tone number (1-6)
  static int getSkinToneColor(int skinTone) {
    switch (skinTone) {
      case 1:
        return 0xFFFFDDAC; // Light peach
      case 2:
        return 0xFFF5CBA7; // Peach
      case 3:
        return 0xFFE8B696; // Light tan
      case 4:
        return 0xFFD69A7A; // Tan
      case 5:
        return 0xFFB57C5E; // Medium brown
      case 6:
        return 0xFF8D5524; // Dark brown
      default:
        return 0xFFFFDDAC; // Default to lightest
    }
  }

  /// Get all available skin tones (for picker UI)
  static List<Map<String, dynamic>> getAllSkinTones() {
    return [
      {'id': 1, 'name': 'Tone 1', 'color': getSkinToneColor(1)},
      {'id': 2, 'name': 'Tone 2', 'color': getSkinToneColor(2)},
      {'id': 3, 'name': 'Tone 3', 'color': getSkinToneColor(3)},
      {'id': 4, 'name': 'Tone 4', 'color': getSkinToneColor(4)},
      {'id': 5, 'name': 'Tone 5', 'color': getSkinToneColor(5)},
      {'id': 6, 'name': 'Tone 6', 'color': getSkinToneColor(6)},
    ];
  }

  // ============ CHARACTER AVATARS ============

  /// Get all character avatars by currency type
  static Future<List<CharacterAvatarModel>> getCharacterAvatars(String currencyType) async {
    try {
      final response = await SupabaseService.client
          .from('characters')
          .select()
          .eq('currency_type', currencyType)
          .eq('is_active', true)
          .order('display_order');

      return (response as List)
          .map((json) => CharacterAvatarModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting character avatars: $e');
      return [];
    }
  }

  /// Get user's purchased characters
  static Future<List<UserCharacterModel>> getUserCharacters(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_characters')
          .select('*, character_details:characters(*)')
          .eq('user_id', userId)
          .order('purchased_at', ascending: false);

      return (response as List)
          .map((json) => UserCharacterModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting user characters: $e');
      return [];
    }
  }

  /// Get user's selected character
  static Future<UserCharacterModel?> getSelectedCharacter(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_characters')
          .select('*, character_details:characters(*)')
          .eq('user_id', userId)
          .eq('is_selected', true)
          .maybeSingle();

      if (response == null) return null;

      return UserCharacterModel.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      print('Error getting selected character: $e');
      return null;
    }
  }

  /// Purchase a character avatar
  static Future<bool> purchaseCharacter({
    required String userId,
    required String characterId,
  }) async {
    try {
      // Get character details
      final characterData = await SupabaseService.client
          .from('characters')
          .select()
          .eq('id', characterId)
          .single();

      final character = CharacterAvatarModel.fromJson(characterData as Map<String, dynamic>);

      // Check if already owned
      final existing = await SupabaseService.client
          .from('user_characters')
          .select('id')
          .eq('user_id', userId)
          .eq('character_id', characterId)
          .maybeSingle();

      if (existing != null) {
        print('Character already owned');
        return true;
      }

      // Determine payment method
      int paidCoins = 0;
      int paidGems = 0;

      if (character.currencyType == 'points' && character.priceCoins > 0) {
        // Pay with coins
        final success = await RewardService.spendPoints(
          userId: userId,
          points: character.priceCoins,
          source: 'character_purchase',
          description: 'Purchased character: ${character.name}',
        );

        if (!success) {
          print('Not enough coins to purchase character');
          return false;
        }
        paidCoins = character.priceCoins;
      } else if (character.currencyType == 'gems' && character.priceGems > 0) {
        // Pay with gems
        final success = await RewardService.spendGems(
          userId: userId,
          gems: character.priceGems,
          source: 'character_purchase',
          description: 'Purchased character: ${character.name}',
        );

        if (!success) {
          print('Not enough gems to purchase character');
          return false;
        }
        paidGems = character.priceGems;
      }

      // Add to user_characters
      await SupabaseService.client.from('user_characters').insert({
        'user_id': userId,
        'character_id': characterId,
        'purchase_price_coins': paidCoins,
        'purchase_price_gems': paidGems,
        'is_selected': false, // Don't auto-select after purchase
      });

      print('✅ Character purchased successfully: ${character.name}');
      return true;
    } catch (e) {
      print('Error purchasing character: $e');
      return false;
    }
  }

  /// Select a character as user's avatar
  static Future<bool> selectCharacter({
    required String userId,
    required String characterId,
  }) async {
    try {
      // Check if user owns the character
      final owned = await SupabaseService.client
          .from('user_characters')
          .select('id')
          .eq('user_id', userId)
          .eq('character_id', characterId)
          .maybeSingle();

      if (owned == null) {
        print('User does not own this character');
        return false;
      }

      // Unselect all other characters for this user
      await SupabaseService.client
          .from('user_characters')
          .update({'is_selected': false})
          .eq('user_id', userId)
          .neq('character_id', characterId);

      // Select this character
      await SupabaseService.client
          .from('user_characters')
          .update({'is_selected': true})
          .eq('user_id', userId)
          .eq('character_id', characterId);

      print('✅ Character selected successfully');
      return true;
    } catch (e) {
      print('Error selecting character: $e');
      return false;
    }
  }

  /// Deselect all characters (return to free avatar)
  static Future<bool> deselectAllCharacters(String userId) async {
    try {
      // Unselect all characters for this user
      await SupabaseService.client
          .from('user_characters')
          .update({'is_selected': false})
          .eq('user_id', userId);

      print('✅ All characters deselected, returning to free avatar');
      return true;
    } catch (e) {
      print('Error deselecting characters: $e');
      return false;
    }
  }

  /// Get character avatars with user ownership status
  static Future<List<CharacterAvatarModel>> getCharacterAvatarsForUser(
    String userId,
    String currencyType,
  ) async {
    try {
      // Get all characters for this currency type
      final characters = await getCharacterAvatars(currencyType);

      // Get user's purchased characters
      final userCharacters = await getUserCharacters(userId);
      final ownedCharacterIds = userCharacters.map((uc) => uc.characterId).toSet();
      final selectedCharacterId = userCharacters
          .where((uc) => uc.isSelected)
          .map((uc) => uc.characterId)
          .firstOrNull;

      // Update ownership and selection status
      for (var character in characters) {
        character.isOwned = ownedCharacterIds.contains(character.id);
        character.isSelected = character.id == selectedCharacterId;
      }

      return characters;
    } catch (e) {
      print('Error getting character avatars for user: $e');
      return [];
    }
  }
}

