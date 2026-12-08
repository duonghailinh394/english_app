import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// 🎵 Trụ sở quản lý Âm thanh Trung tâm (Singleton Architecture)
/// Đảm bảo toàn bộ ứng dụng chỉ có duy nhất 1 luồng Audio chạy, không bao giờ bị đè tiếng.
class AudioLessonManager {
  // 1. Cấu trúc Singleton: Khởi tạo 1 lần, dùng chung toàn App
  static final AudioLessonManager _instance = AudioLessonManager._internal();
  factory AudioLessonManager() => _instance;
  AudioLessonManager._internal();

  // 2. Động cơ Âm thanh Cốt lõi
  final AudioPlayer _player = AudioPlayer();
  String? _currentLoadedPath;
  double _currentSpeed = 1.0;

  // 3. Cổng giao tiếp ra bên ngoài (Getter & Stream) cho Màn hình UI lắng nghe
  AudioPlayer get player => _player;
  bool get isPlaying => _player.playing;
  double get currentSpeed => _currentSpeed;
  String? get currentPath => _currentLoadedPath;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  // ===================================================================
  // 🛠️ CÁC HÀM ĐIỀU KHIỂN LOGIC (Business Logic)
  // ===================================================================

  /// Nạp tệp âm thanh (Có cơ chế chống nạp trùng lặp để tiết kiệm RAM)
  /// Nạp tệp âm thanh (Đã tối ưu hóa chống kẹt trạng thái seek)
  Future<void> loadAudio(String path, {Duration? initialSeek}) async {
    try {
      if (_currentLoadedPath == path) {
        if (initialSeek != null) {
          await _player.seek(initialSeek);
        }
        return; 
      }

      await _player.stop();
      _currentLoadedPath = path;

      // Hỗ trợ cả 2 định dạng đường dẫn (asset chuẩn và asset uri)
      try {
        await _player.setAsset(path, initialPosition: initialSeek);
      } catch (assetErr) {
        debugPrint("⚠️ Audio Manager: Dùng fallback URI cho $path");
        await _player.setUrl("asset:///$path");
        if (initialSeek != null) {
          await _player.seek(initialSeek);
        }
      }

      await _player.setSpeed(_currentSpeed);
      debugPrint("✅ [Audio Manager] Đã nạp thành công: $path");
    } catch (e) {
      debugPrint("❌ [Audio Manager Error] Lỗi nạp tệp $path: $e");
    }
  }

  /// Phát âm thanh (Đã tối ưu hóa tự động tua về đầu nếu tệp đã kết thúc)
  Future<void> play() async {
    try {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      await _player.play();
    } catch (e) {
      debugPrint("❌ [Audio Manager Error] Không thể phát: $e");
    }
  }

  /// Tạm dừng âm thanh (Chuẩn bị cho lúc mở Micro nhận diện giọng nói)
  Future<void> pause() async {
    await _player.pause();
  }

  /// Chuyển đổi trạng thái Phát/Dừng
  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await pause();
    } else {
      await play();
    }
  }

  /// Tua đến một mốc thời gian cụ thể
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  /// Thay đổi tốc độ phát (Tự động xoay vòng 1.0 -> 1.25 -> 0.75)
  void togglePlaybackSpeed() {
    if (_currentSpeed == 1.0) {
      _currentSpeed = 1.25;
    } else if (_currentSpeed == 1.25) {
      _currentSpeed = 0.75;
    } else {
      _currentSpeed = 1.0;
    }
    _player.setSpeed(_currentSpeed);
  }

  /// Dọn dẹp hoàn toàn bộ nhớ (Chỉ gọi khi thoát hẳn bài học)
  Future<void> disposeManager() async {
    await _player.stop();
    _currentLoadedPath = null;
    // Không gọi _player.dispose() ở đây vì Singleton dùng suốt vòng đời App.
  }
}