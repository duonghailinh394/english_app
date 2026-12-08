import 'package:flutter/material.dart';

class EffortlessRule {
  final int ruleNumber;
  final String title;
  final String subtitle;
  final String description;
  final String actionTip;
  final IconData icon;
  final Color themeColor;

  const EffortlessRule({
    required this.ruleNumber,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.actionTip,
    required this.icon,
    required this.themeColor,
  });

  static const List<EffortlessRule> allRules = [
    EffortlessRule(
      ruleNumber: 1,
      title: "Học theo cụm từ, không học từ đơn",
      subtitle: "Always Study Phrases, Not Individual Words",
      description: "Đừng bao giờ ghi nhớ những từ vựng đứng độc lập. Khi bạn học một từ mới, hãy ghi nhớ cả cụm từ hoặc câu chứa từ đó. Cụm từ giúp bạn mang theo ngữ cảnh, cấu trúc và ngữ pháp một cách tự nhiên mà không cần suy nghĩ.",
      actionTip: "💡 Khi gặp từ 'huge', đừng chỉ nhớ nghĩa 'to lớn'. Hãy ghi nhớ cả câu: 'It's a huge, blue, fast car.'",
      icon: Icons.link_rounded,
      themeColor: Color(0xFF1CB0F6),
    ),
    EffortlessRule(
      ruleNumber: 2,
      title: "Không học các quy tắc ngữ pháp",
      subtitle: "Don't Study Grammar Rules",
      description: "Việc cố gắng ghi nhớ các công thức ngữ pháp khô khan làm não bộ bị chậm lại do phải 'tính toán' trước khi nói. Người bản xứ không học ngữ pháp qua sách vở, họ ngấm ngữ pháp qua việc nghe lượng lớn ngôn ngữ thực tế.",
      actionTip: "💡 Ngưng phân tích thì hiện tại hay quá khứ. Hãy để đôi tai ngấm cấu trúc qua các bài Story và Mini-Story.",
      icon: Icons.menu_book_rounded,
      themeColor: Color(0xFF58CC02),
    ),
    EffortlessRule(
      ruleNumber: 3,
      title: "Nghe trước tiên",
      subtitle: "Listen First",
      description: "Nghe là chìa khóa quan trọng nhất trong mọi ngôn ngữ. Bạn phải nghe nhiều trước khi đọc, viết hay nói. Đôi tai phải ngấm âm thanh, ngữ điệu và trọng âm chuẩn thì miệng mới phát âm chính xác được.",
      actionTip: "💡 Dành tối thiểu 60-90 phút mỗi ngày chỉ để lắng nghe audio thụ động và chủ động.",
      icon: Icons.headphones_rounded,
      themeColor: Color(0xFFFF9600),
    ),
    EffortlessRule(
      ruleNumber: 4,
      title: "Học sâu, chậm rãi là tốt nhất",
      subtitle: "Slow, Deep Learning Is Best",
      description: "Đừng vội chuyển bài hay học lướt. Hãy nghe đi nghe lại một bài học trong nhiều ngày cho đến khi thuộc lòng và phản xạ hoàn toàn vô thức. Học một bài thật kỹ tốt hơn học 10 bài mà không nhớ gì.",
      actionTip: "💡 Quy tắc 7 ngày/Unit: Lặp đi lặp lại nội dung cũ đến mức có thể bật ra câu trả lời ngay lập tức.",
      icon: Icons.anchor_rounded,
      themeColor: Color(0xFF9C27B0),
    ),
    EffortlessRule(
      ruleNumber: 5,
      title: "Sử dụng truyện đổi góc nhìn (POV)",
      subtitle: "Use Point of View Stories",
      description: "Lắng nghe cùng một câu chuyện được kể ở các thì khác nhau (quá khứ, hiện tại, tương lai, hoàn thành...). Cách này giúp tiềm thức tự động nắm bắt sự thay đổi của ngữ pháp mà không cần học vẹt công thức.",
      actionTip: "💡 Cảm nhận sự thay đổi âm thanh của động từ khi thầy A.J. chuyển từ thì quá khứ sang tương lai.",
      icon: Icons.update_rounded,
      themeColor: Color(0xFFE91E63),
    ),
    EffortlessRule(
      ruleNumber: 6,
      title: "Nghe tiếng Anh thực tế",
      subtitle: "Listen to Real English",
      description: "Tránh xa những đoạn hội thoại đọc chậm, cứng nhắc trong sách giáo khoa truyền thống. Hãy nghe người bản xứ trò chuyện tự nhiên, sử dụng thành ngữ, tiếng lóng và tốc độ giao tiếp đời thực.",
      actionTip: "💡 Thả lỏng cơ thể, không tra từ điển mọi lúc. Hãy đoán nghĩa từ ngữ cảnh thực tế của câu chuyện.",
      icon: Icons.record_voice_over_rounded,
      themeColor: Color(0xFF009688),
    ),
    EffortlessRule(
      ruleNumber: 7,
      title: "Nghe và trả lời, không lặp lại",
      subtitle: "Listen and Answer, Not Repeat",
      description: "Thay vì bắt chước đọc lại theo băng (kiểu con vẹt), hãy trả lời các câu hỏi cực nhanh do giáo viên đặt ra trong bài Mini-Story. Việc này ép não bộ tư duy trực tiếp bằng tiếng Anh.",
      actionTip: "💡 Khi nghe thầy A.J. hỏi 'Did Carlos buy a new car?', hãy lập tức bật ra câu trả lời 'Yes!'",
      icon: Icons.bolt_rounded,
      themeColor: Color(0xFFFFB300),
    ),
  ];
}