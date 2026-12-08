import 'package:flutter/material.dart';

/// 🎯 Bộ đánh giá độ khớp phát âm và độ trễ phản xạ (Pronunciation & Reflex Evaluator)
class PronunciationEvaluator {
  
  /// Phân tích độ khớp giữa từ khóa mục tiêu và văn bản nhận diện từ Micro
  static double calculateMatchScore(String spokenText, List<String> acceptableKeywords) {
    if (spokenText.isEmpty || acceptableKeywords.isEmpty) return 0.0;
    
    final lowerSpoken = spokenText.toLowerCase().trim();
    
    for (var keyword in acceptableKeywords) {
      final lowerKeyword = keyword.toLowerCase().trim();
      
      // Nếu chứa trọn vẹn từ khóa -> Độ khớp tuyệt đối 100%
      if (lowerSpoken.contains(lowerKeyword)) {
        return 1.0;
      }
      
      // Kiểm tra độ khớp từng phần (Word-by-word matching nâng cao)
      final spokenWords = lowerSpoken.split(' ');
      final keywordWords = lowerKeyword.split(' ');
      
      int matchedCount = 0;
      for (var kw in keywordWords) {
        if (spokenWords.any((sw) => sw.contains(kw) || kw.contains(sw))) {
          matchedCount++;
        }
      }
      
      if (matchedCount > 0) {
        return matchedCount / keywordWords.length;
      }
    }
    
    return 0.0;
  }

  /// Phân loại cấp độ phản xạ dựa trên độ trễ thời gian (Latency) và điểm số
  static ReflexTier evaluateTier(int latencyMs, double matchScore) {
    if (matchScore < 0.5) {
      return ReflexTier(
        label: "⏳ CẦN CỐ GẮNG",
        color: const Color(0xFFFF4B4B),
      );
    }
    
    if (latencyMs < 1200) {
      return ReflexTier(
        label: "⚡ NATIVE INSTINCT",
        color: const Color(0xFFFFB300),
      );
    } else if (latencyMs <= 2500) {
      return ReflexTier(
        label: "🎯 FLUENT REFLEX",
        color: const Color(0xFF58CC02),
      );
    } else {
      return ReflexTier(
        label: "⏳ HESITANT",
        color: const Color(0xFFFF9600),
      );
    }
  }
}

class ReflexTier {
  final String label;
  final Color color;

  ReflexTier({required this.label, required this.color});
}