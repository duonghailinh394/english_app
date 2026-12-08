import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/features/lesson/presentation/screens/home_screen.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/core/services/audio_cache_service.dart';
import 'package:english_app/core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Khởi tạo các dịch vụ cốt lõi đã thống nhất
  await ProgressService.init();
  await AudioCacheService.initEngine();

  try {
    await NotificationService.init();
    await NotificationService.scheduleStreakReminder(hour: 20, minute: 0);
  } catch (_) {}

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Effortless English Reflex',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1CB0F6)),
        useMaterial3: true,
        textTheme: GoogleFonts.nunitoTextTheme(
          Theme.of(context).textTheme,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}