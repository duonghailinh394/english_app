import 'package:english_app/features/lesson/domain/models/quiz_model.dart';

class LessonRepository {
  static const String unitTitle = "Unit 1: The Coffee Run";
  static const String unitObjective = "Phản xạ gọi món và xử lý tình huống tại quầy cà phê";

  /// Chuỗi 5 câu hỏi phản xạ 3 giây liên hoàn (Reflex Drill Loop)
  static final List<QuizQuestion> unit1Questions = [
    // Câu 1: Phản xạ cụm từ cốt lõi
    const QuizQuestion(
      id: 'u1_q1',
      prompt: "Tôi muốn gọi một ly cà phê đá",
      contextHint: "Tình huống: Gọi món cơ bản",
      targetSentence: ["I", "would", "like", "an", "iced", "coffee"],
      options: [
        WordToken(id: 'w1', text: "like", phonetics: "/laɪk/", stressPattern: [1]),
        WordToken(id: 'w2', text: "coffee", phonetics: "/ˈkɒf.i/", stressPattern: [1, 0]),
        WordToken(id: 'w3', text: "tea", phonetics: "/tiː/", stressPattern: [1]),
        WordToken(id: 'w4', text: "would", phonetics: "/wʊd/", stressPattern: [0]),
        WordToken(id: 'w5', text: "I", phonetics: "/aɪ/", stressPattern: [1]),
        WordToken(id: 'w6', text: "an", phonetics: "/ən/", stressPattern: [0]),
        WordToken(id: 'w7', text: "iced", phonetics: "/aɪst/", stressPattern: [1]),
        WordToken(id: 'w8', text: "hot", phonetics: "/hɒt/", stressPattern: [1]),
      ],
    ),

    // Câu 2: Phản xạ tùy biến độ ngọt/sữa
    const QuizQuestion(
      id: 'u1_q2',
      prompt: "Cho tôi ít đường và thêm sữa tươi",
      contextHint: "Tình huống: Tùy chỉnh khẩu vị",
      targetSentence: ["Less", "sugar", "and", "extra", "fresh", "milk"],
      options: [
        WordToken(id: 'w201', text: "Less", phonetics: "/les/", stressPattern: [1]),
        WordToken(id: 'w202', text: "sugar", phonetics: "/ˈʃʊɡ.ər/", stressPattern: [1, 0]),
        WordToken(id: 'w203', text: "and", phonetics: "/ænd/", stressPattern: [0]),
        WordToken(id: 'w204', text: "extra", phonetics: "/ˈek.strə/", stressPattern: [1, 0]),
        WordToken(id: 'w205', text: "fresh", phonetics: "/freʃ/", stressPattern: [1]),
        WordToken(id: 'w206', text: "milk", phonetics: "/mɪlk/", stressPattern: [1]),
        WordToken(id: 'w207', text: "more", phonetics: "/mɔːr/", stressPattern: [1]),
        WordToken(id: 'w208', text: "water", phonetics: "/ˈwɔː.tər/", stressPattern: [1, 0]),
      ],
    ),

    // Câu 3: Phản xạ hình thức phục vụ
    const QuizQuestion(
      id: 'u1_q3',
      prompt: "Uống tại đây hay mang về?",
      contextHint: "Tình huống: Thu ngân hỏi hình thức phục vụ",
      targetSentence: ["For", "here", "or", "to", "go"],
      options: [
        WordToken(id: 'w301', text: "For", phonetics: "/fɔːr/", stressPattern: [0]),
        WordToken(id: 'w302', text: "here", phonetics: "/hɪər/", stressPattern: [1]),
        WordToken(id: 'w303', text: "or", phonetics: "/ɔːr/", stressPattern: [0]),
        WordToken(id: 'w304', text: "to", phonetics: "/tuː/", stressPattern: [0]),
        WordToken(id: 'w305', text: "go", phonetics: "/ɡəʊ/", stressPattern: [1]),
        WordToken(id: 'w306', text: "take", phonetics: "/teɪk/", stressPattern: [1]),
        WordToken(id: 'w307', text: "stay", phonetics: "/steɪ/", stressPattern: [1]),
      ],
    ),

    // Câu 4: Phản xạ xử lý hết nguyên liệu
    const QuizQuestion(
      id: 'u1_q4',
      prompt: "Chúng tôi hết sữa tươi rồi",
      contextHint: "Tình huống: Nhân viên thông báo hết món",
      targetSentence: ["We", "are", "out", "of", "fresh", "milk"],
      options: [
        WordToken(id: 'w401', text: "We", phonetics: "/wiː/", stressPattern: [0]),
        WordToken(id: 'w402', text: "are", phonetics: "/ɑːr/", stressPattern: [0]),
        WordToken(id: 'w403', text: "out", phonetics: "/aʊt/", stressPattern: [1]),
        WordToken(id: 'w404', text: "of", phonetics: "/əv/", stressPattern: [0]),
        WordToken(id: 'w405', text: "fresh", phonetics: "/freʃ/", stressPattern: [1]),
        WordToken(id: 'w406', text: "milk", phonetics: "/mɪlk/", stressPattern: [1]),
        WordToken(id: 'w407', text: "no", phonetics: "/nəʊ/", stressPattern: [1]),
        WordToken(id: 'w408', text: "have", phonetics: "/hæv/", stressPattern: [0]),
      ],
    ),

    // Câu 5: Phản xạ phương thức thanh toán
    const QuizQuestion(
      id: 'u1_q5',
      prompt: "Tôi có thể thanh toán bằng thẻ tín dụng không?",
      contextHint: "Tình huống: Thanh toán hóa đơn",
      targetSentence: ["Can", "I", "pay", "by", "credit", "card"],
      options: [
        WordToken(id: 'w501', text: "Can", phonetics: "/kæn/", stressPattern: [0]),
        WordToken(id: 'w502', text: "I", phonetics: "/aɪ/", stressPattern: [1]),
        WordToken(id: 'w503', text: "pay", phonetics: "/peɪ/", stressPattern: [1]),
        WordToken(id: 'w504', text: "by", phonetics: "/baɪ/", stressPattern: [0]),
        WordToken(id: 'w505', text: "credit", phonetics: "/ˈkred.ɪt/", stressPattern: [1, 0]),
        WordToken(id: 'w506', text: "card", phonetics: "/kɑːd/", stressPattern: [1]),
        WordToken(id: 'w507', text: "with", phonetics: "/wɪð/", stressPattern: [0]),
        WordToken(id: 'w508', text: "cash", phonetics: "/kæʃ/", stressPattern: [1]),
      ],
    ),
  ];
}