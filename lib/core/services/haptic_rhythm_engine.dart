import 'dart:async';
import 'package:english_app/core/services/haptic_service.dart';

class HapticRhythmEngine {
  static Future<void> playPulse() async {
    await HapticService.lightImpact();
  }

  static Future<void> playRhythmPattern(List<int> pattern, {int intervalMs = 120}) async {
    for (final beat in pattern) {
      if (beat == 1) {
        await HapticService.mediumImpact();
      } else {
        await HapticService.lightImpact();
      }
      await Future.delayed(Duration(milliseconds: intervalMs));
    }
  }

  /// Cầu nối thông minh: Tự động tiếp nhận cả List<int> lẫn String từ QuizScreen
  static Future<void> playWordStressPattern(dynamic pattern) async {
    List<int> intPattern = [];
    
    if (pattern is List<int>) {
      intPattern = pattern;
    } else if (pattern is String) {
      // Tự động bóc tách chuỗi ký tự (ví dụ "101" hoặc "[1,0,1]") thành danh sách số nguyên
      intPattern = pattern
          .replaceAll(RegExp(r'[^01]'), '')
          .split('')
          .map((e) => int.tryParse(e) ?? 0)
          .toList();
    }

    if (intPattern.isNotEmpty) {
      await HapticService.playStressPattern(intPattern);
    }
  }
}