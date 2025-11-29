import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors - Deep Blues (Nostalgic Night Sky)
  static const Color deepBlue1 = Color(0xFF1a1a2e);
  static const Color deepBlue2 = Color(0xFF16213e);
  static const Color deepBlue3 = Color(0xFF0f3460);
  
  // Accent Colors - Purple (Future & Creativity)
  static const Color primaryPurple = Color(0xFF6B4CE6);
  static const Color lightPurple = Color(0xFF9D7FEA);
  
  // Bronze/Metallic (Vintage Capsule Aesthetic)
  static const Color bronze = Color(0xFFCD7F32);
  static const Color lightBronze = Color(0xFFE6A85C);
  static const Color darkBronze = Color(0xFF8B5A2B);
  
  // Warm Amber Accents (Warmth & Nostalgia)
  static const Color warmAmber = Color(0xFFFFB347);
  static const Color lightAmber = Color(0xFFFFCC80);
  static const Color darkAmber = Color(0xFFFF9800);
  
  // Additional Accent Colors
  static const Color pink = Color(0xFFFF6B9D);
  static const Color teal = Color(0xFF4ECDC4);
  
  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  
  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryPurple, lightPurple],
  );
  
  static const LinearGradient bronzeGradient = LinearGradient(
    colors: [bronze, lightBronze],
  );
  
  static const LinearGradient amberGradient = LinearGradient(
    colors: [darkAmber, warmAmber, lightAmber],
  );
  
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [deepBlue1, deepBlue2, deepBlue3],
  );
  
  static const LinearGradient celebrationGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primaryPurple,
      lightPurple,
      pink,
      warmAmber,
    ],
  );
}
