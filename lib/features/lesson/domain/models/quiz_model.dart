enum QuestionType { translateToEnglish, listenAndBuild }

class WordToken {
  final String id;
  final String text;
  final String? phonetics;       // Ký hiệu phiên âm quốc tế (IPA), ví dụ: /ˈkɔː.fi/
  final List<int> stressPattern; // 1: âm tiết nhấn trọng âm, 0: âm tiết phụ

  const WordToken({
    required this.id,
    required this.text,
    this.phonetics,
    this.stressPattern = const [1], // Mặc định từ đơn tiết rung 1 nhịp
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WordToken && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class QuizQuestion {
  final String id;
  final String prompt;               // Câu đề bài tiếng Việt
  final String contextHint;          // Gợi ý ngữ cảnh sử dụng thực tế
  final List<String> targetSentence; // Thứ tự chuỗi từ vựng đáp án chuẩn
  final List<WordToken> options;     // Ngân hàng từ gợi ý (Word Bank)
  final QuestionType type;

  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.contextHint,
    required this.targetSentence,
    required this.options,
    this.type = QuestionType.translateToEnglish,
  });
}