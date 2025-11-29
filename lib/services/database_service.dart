import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class DatabaseService {
  static SupabaseClient get _client => SupabaseService.client;

  // ============================================
  // PROFILE METHODS
  // ============================================

  /// Get user profile
  static Future<Map<String, dynamic>?> getProfile(String userId) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return response;
  }

  /// Update user profile
  static Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? avatarUrl,
    String? bio,
  }) async {
    final updates = <String, dynamic>{
      'id': userId,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (fullName != null) updates['full_name'] = fullName;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    if (bio != null) updates['bio'] = bio;

    await _client.from('profiles').upsert(updates);
  }

  // ============================================
  // CAPSULE METHODS
  // ============================================

  /// Create a new capsule
  static Future<Map<String, dynamic>> createCapsule({
    required String userId,
    required String title,
    String? description,
    required DateTime unlockDate,
  }) async {
    final response = await _client
        .from('capsules')
        .insert({
          'user_id': userId,
          'title': title,
          'description': description,
          'unlock_date': unlockDate.toIso8601String(),
        })
        .select()
        .single();
    return response;
  }

  /// Get all capsules for a user (owned + shared)
  static Future<List<Map<String, dynamic>>> getCapsules(String userId) async {
    // Get owned capsules
    final ownedCapsules = await _client
        .from('capsules')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    
    // Get shared capsules (where user is a recipient)
    final sharedCapsuleIds = await _client
        .from('capsule_recipients')
        .select('capsule_id')
        .eq('recipient_user_id', userId);
    
    List<Map<String, dynamic>> sharedCapsules = [];
    if (sharedCapsuleIds.isNotEmpty) {
      final capsuleIds = sharedCapsuleIds
          .map((r) => r['capsule_id'] as String)
          .toList();
      
      sharedCapsules = await _client
          .from('capsules')
          .select()
          .inFilter('id', capsuleIds)
          .order('created_at', ascending: false);
    }
    
    // Combine and return all capsules
    final allCapsules = [...ownedCapsules, ...sharedCapsules];
    return List<Map<String, dynamic>>.from(allCapsules);
  }

  /// Get a single capsule by ID
  static Future<Map<String, dynamic>?> getCapsule(String capsuleId) async {
    final response = await _client
        .from('capsules')
        .select()
        .eq('id', capsuleId)
        .maybeSingle();
    return response;
  }

  /// Get locked capsules
  static Future<List<Map<String, dynamic>>> getLockedCapsules(
      String userId) async {
    final response = await _client
        .from('capsules')
        .select()
        .eq('user_id', userId)
        .eq('is_unlocked', false)
        .order('unlock_date', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Get unlocked capsules
  static Future<List<Map<String, dynamic>>> getUnlockedCapsules(
      String userId) async {
    final response = await _client
        .from('capsules')
        .select()
        .eq('user_id', userId)
        .eq('is_unlocked', true)
        .order('unlock_date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Update capsule
  static Future<void> updateCapsule({
    required String capsuleId,
    String? title,
    String? description,
    DateTime? unlockDate,
    bool? isUnlocked,
  }) async {
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (title != null) updates['title'] = title;
    if (description != null) updates['description'] = description;
    if (unlockDate != null) {
      updates['unlock_date'] = unlockDate.toIso8601String();
    }
    if (isUnlocked != null) updates['is_unlocked'] = isUnlocked;

    await _client.from('capsules').update(updates).eq('id', capsuleId);
  }

  /// Delete capsule
  static Future<void> deleteCapsule(String capsuleId) async {
    await _client.from('capsules').delete().eq('id', capsuleId);
  }

  /// Unlock capsule manually
  static Future<void> unlockCapsule(String capsuleId) async {
    await _client
        .from('capsules')
        .update({'is_unlocked': true}).eq('id', capsuleId);
  }

  // ============================================
  // CAPSULE MEDIA METHODS
  // ============================================

  /// Add media to capsule
  static Future<Map<String, dynamic>> addCapsuleMedia({
    required String capsuleId,
    required String mediaType, // 'photo', 'video', 'audio'
    required String fileUrl,
    String? fileName,
    int? fileSize,
    String? thumbnailUrl,
  }) async {
    final response = await _client
        .from('capsule_media')
        .insert({
          'capsule_id': capsuleId,
          'media_type': mediaType,
          'file_url': fileUrl,
          'file_name': fileName,
          'file_size': fileSize,
          'thumbnail_url': thumbnailUrl,
        })
        .select()
        .single();
    return response;
  }

  /// Get media for a capsule
  static Future<List<Map<String, dynamic>>> getCapsuleMedia(
      String capsuleId) async {
    final response = await _client
        .from('capsule_media')
        .select()
        .eq('capsule_id', capsuleId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Delete media
  static Future<void> deleteCapsuleMedia(String mediaId) async {
    await _client.from('capsule_media').delete().eq('id', mediaId);
  }

  // ============================================
  // CAPSULE NOTES METHODS
  // ============================================

  /// Add note to capsule
  static Future<Map<String, dynamic>> addCapsuleNote({
    required String capsuleId,
    required String content,
  }) async {
    final response = await _client
        .from('capsule_notes')
        .insert({
          'capsule_id': capsuleId,
          'content': content,
        })
        .select()
        .single();
    return response;
  }

  /// Get notes for a capsule
  static Future<List<Map<String, dynamic>>> getCapsuleNotes(
      String capsuleId) async {
    final response = await _client
        .from('capsule_notes')
        .select()
        .eq('capsule_id', capsuleId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Update note
  static Future<void> updateCapsuleNote({
    required String noteId,
    required String content,
  }) async {
    await _client.from('capsule_notes').update({
      'content': content,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', noteId);
  }

  /// Delete note
  static Future<void> deleteCapsuleNote(String noteId) async {
    await _client.from('capsule_notes').delete().eq('id', noteId);
  }

  // ============================================
  // ACTIVITY LOG METHODS
  // ============================================

  /// Get activity log for user
  static Future<List<Map<String, dynamic>>> getActivityLog(
    String userId, {
    int limit = 50,
  }) async {
    final response = await _client
        .from('activity_log')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Add activity log entry (usually done by triggers, but can be manual)
  static Future<void> addActivityLog({
    required String userId,
    required String activityType, // 'created', 'unlocked', 'updated', 'deleted'
    String? capsuleId,
    String? description,
  }) async {
    await _client.from('activity_log').insert({
      'user_id': userId,
      'activity_type': activityType,
      'capsule_id': capsuleId,
      'description': description,
    });
  }

  // ============================================
  // STATISTICS METHODS
  // ============================================

  /// Get user statistics
  static Future<Map<String, dynamic>> getUserStats(String userId) async {
    final capsules = await getCapsules(userId);
    final locked = capsules.where((c) => c['is_unlocked'] == false).length;
    final unlocked = capsules.where((c) => c['is_unlocked'] == true).length;

    return {
      'total_capsules': capsules.length,
      'locked_capsules': locked,
      'unlocked_capsules': unlocked,
    };
  }

  /// Get capsule with full details (media + notes)
  static Future<Map<String, dynamic>?> getCapsuleWithDetails(
      String capsuleId) async {
    final capsule = await getCapsule(capsuleId);
    if (capsule == null) return null;

    final media = await getCapsuleMedia(capsuleId);
    final notes = await getCapsuleNotes(capsuleId);

    return {
      ...capsule,
      'media': media,
      'notes': notes,
    };
  }

  // ============================================
  // STORAGE METHODS
  // ============================================

  /// Upload file to storage
  /// Note: filePath should be a File object or Uint8List in production
  /// This is a simplified version - update based on your file handling
  static Future<String> uploadFile({
    required String userId,
    required String capsuleId,
    required dynamic fileData, // File object or Uint8List
    required String fileName,
  }) async {
    await _client.storage.from('capsule-media').uploadBinary(
          '$userId/$capsuleId/$fileName',
          fileData,
        );

    // Get public URL
    final url = _client.storage
        .from('capsule-media')
        .getPublicUrl('$userId/$capsuleId/$fileName');

    return url;
  }

  /// Delete file from storage
  static Future<void> deleteFile({
    required String userId,
    required String capsuleId,
    required String fileName,
  }) async {
    await _client.storage
        .from('capsule-media')
        .remove(['$userId/$capsuleId/$fileName']);
  }

  /// Get file URL
  static String getFileUrl({
    required String userId,
    required String capsuleId,
    required String fileName,
  }) {
    return _client.storage
        .from('capsule-media')
        .getPublicUrl('$userId/$capsuleId/$fileName');
  }

  // ============================================
  // CAPSULE RECIPIENTS METHODS
  // ============================================

  /// Add recipients to a capsule
  static Future<void> addCapsuleRecipients({
    required String capsuleId,
    required String sharedByUserId,
    required List<String> recipientEmails,
  }) async {
    // First, get user IDs from emails
    final List<Map<String, dynamic>> recipients = [];
    
    for (final email in recipientEmails) {
      try {
        // Use the RPC function to get user ID by email
        final userId = await getUserIdByEmail(email);
        
        if (userId != null && userId != sharedByUserId) {
          // Don't add yourself as a recipient
          recipients.add({
            'capsule_id': capsuleId,
            'recipient_user_id': userId,
            'shared_by_user_id': sharedByUserId,
          });
          debugPrint('✅ Added recipient: $email -> $userId');
        } else if (userId == sharedByUserId) {
          debugPrint('⚠️ Skipping self as recipient: $email');
        } else {
          debugPrint('❌ User not found for email: $email');
        }
      } catch (e) {
        debugPrint('❌ Error finding user with email $email: $e');
      }
    }
    
    if (recipients.isNotEmpty) {
      await _client.from('capsule_recipients').insert(recipients);
      debugPrint('✅ Successfully added ${recipients.length} recipients');
    } else {
      debugPrint('⚠️ No valid recipients to add');
    }
  }

  /// Get recipients for a capsule
  static Future<List<Map<String, dynamic>>> getCapsuleRecipients(
      String capsuleId) async {
    final response = await _client
        .from('capsule_recipients')
        .select('*, profiles!recipient_user_id(full_name, avatar_url)')
        .eq('capsule_id', capsuleId);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Remove a recipient from a capsule
  static Future<void> removeCapsuleRecipient({
    required String capsuleId,
    required String recipientUserId,
  }) async {
    await _client
        .from('capsule_recipients')
        .delete()
        .eq('capsule_id', capsuleId)
        .eq('recipient_user_id', recipientUserId);
  }

  /// Get user ID by email
  static Future<String?> getUserIdByEmail(String email) async {
    try {
      // This is a workaround since we can't directly query auth.users
      // In production, you'd want to create a server-side function for this
      final response = await _client.rpc('get_user_id_by_email', params: {
        'user_email': email,
      });
      return response as String?;
    } catch (e) {
      debugPrint('Error getting user ID by email: $e');
      return null;
    }
  }

  /// Get user email by user ID
  static Future<String?> getUserEmailById(String userId) async {
    try {
      final response = await _client.rpc('get_user_email_by_id', params: {
        'user_id': userId,
      });
      return response as String?;
    } catch (e) {
      debugPrint('Error getting user email by ID: $e');
      return null;
    }
  }
}