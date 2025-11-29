import 'package:flutter/material.dart';

class Capsule {
  final String id;
  final String title;
  final IconData icon;
  final DateTime unlockDate;
  final Color color;
  final String emoji;

  Capsule({
    required this.id,
    required this.title,
    required this.icon,
    required this.unlockDate,
    required this.color,
    required this.emoji,
  });

  int get daysUntilUnlock {
    final now = DateTime.now();
    final difference = unlockDate.difference(now);
    return difference.inDays;
  }

  bool get isAlmostReady => daysUntilUnlock <= 30;
  bool get isUnlocked => daysUntilUnlock <= 0;

  String get countdownText {
    if (isUnlocked) return 'Ready to unlock!';
    if (daysUntilUnlock == 0) return 'Unlocks today!';
    if (daysUntilUnlock == 1) return '1 day!';
    if (isAlmostReady) return '$daysUntilUnlock days!';
    return '$daysUntilUnlock days';
  }
}
