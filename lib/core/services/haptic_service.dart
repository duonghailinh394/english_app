import 'package:flutter/services.dart';

class HapticService {
  static Future<void> lightImpact() async {
    await HapticFeedback.lightImpact();
  }

  static Future<void> mediumImpact() async {
    await HapticFeedback.mediumImpact();
  }

  static Future<void> heavyImpact() async {
    await HapticFeedback.heavyImpact();
  }

  static Future<void> selection() async {
    await HapticFeedback.selectionClick();
  }

  static Future<void> success() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.heavyImpact();
  }

  static Future<void> tapWord() async {
    await HapticFeedback.selectionClick();
  }

  static Future<void> pocketPrompt() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 140));
    await HapticFeedback.mediumImpact();
  }

  static Future<void> pocketSuccess() async {
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.mediumImpact();
  }

  static Future<void> playStressPattern(List<int> pattern) async {
    for (final stress in pattern) {
      if (stress == 1) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
      await Future.delayed(const Duration(milliseconds: 120));
    }
  }
}