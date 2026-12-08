import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// 🎤 Trụ sở quản lý Nhận diện Giọng nói (Singleton Architecture)
/// Tách biệt hoàn toàn logic Micro khỏi giao diện UI, chống xung đột phần cứng với Audio.
class SpeechService {
  // 1. Cấu trúc Singleton độc lập
  static final SpeechService _instance = SpeechService._internal();
  factory SpeechService() => _instance;
  SpeechService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;

  bool get isAvailable => _isAvailable;
  bool get isListening => _isListening;

  /// Khởi tạo bộ nhận diện giọng nói
  Future<bool> initialize({
    required Function(String errorMsg) onError,
    required Function(String status) onStatus,
  }) async {
    try {
      _isAvailable = await _speech.initialize(
        onError: (val) {
          _isListening = false;
          onError(val.errorMsg);
        },
        onStatus: (status) {
          if (status == 'notListening') {
            _isListening = false;
          }
          onStatus(status);
        },
      );
      debugPrint("✅ [Speech Service] Khởi tạo thành công: Khả dụng = $_isAvailable");
    } catch (e) {
      debugPrint("❌ [Speech Service Error] Không thể khởi tạo STT: $e");
      _isAvailable = false;
    }
    return _isAvailable;
  }

  /// Bắt đầu lắng nghe giọng nói của học viên
  Future<void> startListening({
    required Function(String recognizedText) onResult,
    Duration listenFor = const Duration(seconds: 5),
    Duration pauseFor = const Duration(seconds: 2),
  }) async {
    if (!_isAvailable) {
      debugPrint("⚠️ [Speech Service] Micro chưa sẵn sàng hoặc không khả dụng.");
      return;
    }

    _isListening = true;
    try {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords);
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: "en_US",
          listenFor: listenFor,
          pauseFor: pauseFor,
          listenMode: stt.ListenMode.confirmation,
          cancelOnError: true,
          partialResults: true,
        ),
      );
    } catch (e) {
      _isListening = false;
      debugPrint("❌ [Speech Service Error] Lỗi khi đang nghe: $e");
    }
  }

  /// Dừng lắng nghe ngay lập tức
  Future<void> stopListening() async {
    _isListening = false;
    try {
      await _speech.stop();
    } catch (e) {
      debugPrint("❌ [Speech Service Error] Lỗi dừng micro: $e");
    }
  }
}