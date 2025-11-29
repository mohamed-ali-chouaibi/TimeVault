import 'package:flutter/material.dart';

// Maps to activity_log.activity_type in Supabase
// Schema: CHECK (activity_type IN ('created', 'unlocked', 'updated', 'deleted'))
enum ActivityType {
  created,
  unlocked,
  updated,
  deleted,
}

class Activity {
  final String id;
  final ActivityType type;
  final String title;
  final String description;
  final String subtitle;
  final DateTime timestamp;
  final String? capsuleName;
  final String? details;
  final String? capsuleId;
  final String? iconPath; // SVG asset path instead of IconData
  final Color? color;
  final String? emoji;

  Activity({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.subtitle = '',
    required this.timestamp,
    this.capsuleName,
    this.details,
    this.capsuleId,
    this.iconPath,
    this.color,
    this.emoji,
  });

  /// Create Activity from Supabase activity_log row
  factory Activity.fromSupabase(Map<String, dynamic> data) {
    final activityType = _parseActivityType(data['activity_type']);
    final description = data['description'] ?? '';
    
    return Activity(
      id: data['id'],
      type: activityType,
      title: _getTitleForType(activityType, description),
      description: description,
      subtitle: _getSubtitleForType(activityType),
      timestamp: DateTime.parse(data['created_at']),
      capsuleId: data['capsule_id'],
      iconPath: _getIconPathForType(activityType),
      color: _getColorForType(activityType),
      emoji: _getEmojiForType(activityType),
    );
  }

  /// Convert Activity to Supabase format
  Map<String, dynamic> toSupabase(String userId) {
    return {
      'user_id': userId,
      'activity_type': type.name,
      'capsule_id': capsuleId,
      'description': description,
    };
  }

  static ActivityType _parseActivityType(String? type) {
    switch (type?.toLowerCase()) {
      case 'created':
        return ActivityType.created;
      case 'unlocked':
        return ActivityType.unlocked;
      case 'updated':
        return ActivityType.updated;
      case 'deleted':
        return ActivityType.deleted;
      default:
        return ActivityType.created;
    }
  }

  static String _getTitleForType(ActivityType type, String description) {
    switch (type) {
      case ActivityType.created:
        return 'Capsule Created';
      case ActivityType.unlocked:
        return 'Capsule Unlocked';
      case ActivityType.updated:
        return 'Capsule Updated';
      case ActivityType.deleted:
        return 'Capsule Deleted';
    }
  }

  static String _getSubtitleForType(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return 'New time capsule sealed';
      case ActivityType.unlocked:
        return 'Time capsule opened';
      case ActivityType.updated:
        return 'Capsule details modified';
      case ActivityType.deleted:
        return 'Capsule removed';
    }
  }

  static String _getIconPathForType(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return 'assets/icons/add_circle.svg';
      case ActivityType.unlocked:
        return 'assets/icons/capsule_unlocked.svg';
      case ActivityType.updated:
        return 'assets/icons/edit.svg';
      case ActivityType.deleted:
        return 'assets/icons/delete.svg';
    }
  }

  static Color _getColorForType(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return const Color(0xFF4ECDC4);
      case ActivityType.unlocked:
        return const Color(0xFFFFB347);
      case ActivityType.updated:
        return const Color(0xFF6B4CE6);
      case ActivityType.deleted:
        return const Color(0xFFFF6B6B);
    }
  }

  static String _getEmojiForType(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return 'capsule_box';
      case ActivityType.unlocked:
        return 'capsule_unlocked';
      case ActivityType.updated:
        return 'edit';
      case ActivityType.deleted:
        return 'delete';
    }
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }
}
