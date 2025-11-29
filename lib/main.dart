import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase with error handling
  try {
    await SupabaseService.initialize();
    debugPrint('✅ Supabase initialized successfully');
  } catch (e) {
    debugPrint('⚠️ Supabase initialization error: $e');
    // Continue anyway - app can still run
  }
  
  runApp(const TimeVaultApp());
}

class TimeVaultApp extends StatelessWidget {
  const TimeVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TimeVault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B4CE6),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF6B4CE6), // Purple
          secondary: const Color(0xFFCD7F32), // Bronze
          tertiary: const Color(0xFFFFB347), // Warm Amber
        ),
        fontFamily: 'SF Pro Display',
      ),
      home: const SplashScreen(),
    );
  }
}
