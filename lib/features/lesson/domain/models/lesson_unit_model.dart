class LessonUnit {
  final String id;
  final String title;
  final String subtitle;
  final String storyAudioPath;
  final String transcriptPath;
  final List<TranscriptSegment> transcriptSegments;
  final List<MiniStoryTrack> miniStories;
  final List<VocabItem> vocabList; // ⭐ Nguồn dữ liệu từ vựng chuẩn phục vụ cho Vocab Studio
  final String? povAudioPath;
  final String? vocabAudioPath;
  final bool isUnlocked;
  final int crowns;

  const LessonUnit({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.storyAudioPath,
    required this.transcriptPath,
    this.transcriptSegments = const [],
    this.miniStories = const [],
    this.vocabList = const [],
    this.povAudioPath,
    this.vocabAudioPath,
    this.isUnlocked = false,
    this.crowns = 0,
  });

  /// Tự động trích xuất số thứ tự Unit từ ID (ví dụ: 'unit_01_kiss' -> 1, 'unit_02' -> 2)
  int get unitNumber {
    final match = RegExp(r'\d+').firstMatch(id);
    if (match != null) {
      return int.tryParse(match.group(0)!) ?? 1;
    }
    return 1;
  }

  /// Kiểm tra xem Unit này có bài học Mini-Story hay không
  bool get hasMiniStory => miniStories.isNotEmpty;

  /// Kiểm tra xem Mini-Story có nhiều phần (Part A, Part B, Part C,...) hay không
  bool get hasMultipleMiniStories => miniStories.length > 1;

  /// Kiểm tra xem Unit có dữ liệu từ vựng cho Vocab Studio hay không
  bool get hasVocab => vocabList.isNotEmpty;

  /// ⭐ NGUỒN SỰ THẬT DUY NHẤT: Kiểm tra Unit có file âm thanh POV hay không
  /// Nếu false, giao diện InteractiveStoryScreen sẽ ẩn hoàn toàn thanh điều khiển âm thanh
  bool get hasPov => povAudioPath != null && povAudioPath!.trim().isNotEmpty;

  /// Tổng số câu hỏi phản xạ có trong toàn bộ các phần Mini-Story của Unit
  int get totalCuesCount {
    int total = 0;
    for (var track in miniStories) {
      total += track.cues.length;
    }
    return total;
  }

  /// ⭐ TÍNH TOÁN TỶ LỆ TIẾN ĐỘ CHU KỲ HỌC SÂU (Mặc định chuẩn 7 ngày: 0.0 -> 1.0)
  /// Phục vụ vẽ Activity Progress Ring trên bản đồ học tập
  double calculateProgress(int qualifiedDays, [int targetDays = 7]) {
    if (targetDays <= 0) return 0.0;
    return (qualifiedDays / targetDays).clamp(0.0, 1.0);
  }

  /// ⭐ HÀM COPYWITH CHUẨN XÁC ĐẢM BẢO TÍNH BẤT BIẾN CHO HỆ THỐNG KHÓA CỨNG
  LessonUnit copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? storyAudioPath,
    String? transcriptPath,
    List<TranscriptSegment>? transcriptSegments,
    List<MiniStoryTrack>? miniStories,
    List<VocabItem>? vocabList,
    String? povAudioPath,
    String? vocabAudioPath,
    bool? isUnlocked,
    int? crowns,
  }) {
    return LessonUnit(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      storyAudioPath: storyAudioPath ?? this.storyAudioPath,
      transcriptPath: transcriptPath ?? this.transcriptPath,
      transcriptSegments: transcriptSegments ?? this.transcriptSegments,
      miniStories: miniStories ?? this.miniStories,
      vocabList: vocabList ?? this.vocabList,
      povAudioPath: povAudioPath ?? this.povAudioPath,
      vocabAudioPath: vocabAudioPath ?? this.vocabAudioPath,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      crowns: crowns ?? this.crowns,
    );
  }
}

class TranscriptSegment {
  final Duration start;
  final Duration end;
  final String text;

  const TranscriptSegment({
    required this.start,
    required this.end,
    required this.text,
  });
}

class MiniStoryTrack {
  final String partId;
  final String title;
  final String audioPath;
  final List<ReflexCue> cues;

  const MiniStoryTrack({
    required this.partId,
    required this.title,
    required this.audioPath,
    this.cues = const [],
  });

  MiniStoryTrack copyWith({
    String? partId,
    String? title,
    String? audioPath,
    List<ReflexCue>? cues,
  }) {
    return MiniStoryTrack(
      partId: partId ?? this.partId,
      title: title ?? this.title,
      audioPath: audioPath ?? this.audioPath,
      cues: cues ?? this.cues,
    );
  }
}

class ReflexCue {
  final String id;
  final Duration questionEnd;
  final Duration answerResume;
  final String questionText;
  final List<String> acceptableKeywords;
  final String sampleAnswer;
  final List<int> stressPattern;

  const ReflexCue({
    required this.id,
    required this.questionEnd,
    required this.answerResume,
    required this.questionText,
    required this.acceptableKeywords,
    required this.sampleAnswer,
    required this.stressPattern,
  });
}

/// ⭐ LỚP MÔ HÌNH CHUẨN DUY NHẤT (SINGLE SOURCE OF TRUTH) CHO TỪ VỰNG TOÀN DỰ ÁN
class VocabItem {
  final String id;
  final String word;
  final String ipa;
  final String partOfSpeech; // Từ loại: NOUN, VERB, ADJECTIVE, IDIOM...
  final String definition;   // Định nghĩa tiếng Anh nguyên bản (Không dịch tiếng Việt)
  final String sentence;     // Câu hoàn chỉnh trích từ bài Story phục vụ Sub-tab 2
  final Duration audioTimestamp;
  final Duration duration;

  const VocabItem({
    required this.id,
    required this.word,
    required this.ipa,
    required this.partOfSpeech,
    required this.definition,
    required this.sentence,
    required this.audioTimestamp,
    required this.duration,
  });
}