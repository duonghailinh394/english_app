import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/haptic_rhythm_engine.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';
import 'package:english_app/features/lesson/data/unit_01_data.dart';
import 'package:english_app/features/lesson/presentation/screens/celebration_screen.dart';

class QuizScreen extends StatefulWidget {
  final LessonUnit? unit;

  const QuizScreen({super.key, this.unit});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<Map<String, String>> _quizPool = [];
  int _currentIndex = 0;
  int _score = 0;

  Timer? _timer;
  int _timeLeft = 15;
  static const int _maxTimePerQuestion = 15;

  List<String> _shuffledWords = [];
  final List<String> _selectedWords = [];
  bool? _isCorrectAnswer;

  @override
  void initState() {
    super.initState();
    _loadQuizData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Thuật toán Smart Sentence Splitter chuẩn cú pháp: Trích xuất và phân tách câu từ story
  void _loadQuizData() {
    final activeUnit = widget.unit ?? Unit01KissRepository.unit1;
    List<Map<String, String>> loadedPool = [];

    try {
      final dynamic unitDyn = activeUnit;
      
      // 1. Trích xuất trực tiếp từ các thuộc tính danh sách câu/dialogue/story
      Iterable<dynamic>? rawList;
      try { rawList = unitDyn.stories as Iterable<dynamic>?; } catch (_) {
        try { rawList = unitDyn.sentences as Iterable<dynamic>?; } catch (_) {
          try { rawList = unitDyn.dialogues as Iterable<dynamic>?; } catch (_) {
            try { rawList = unitDyn.items as Iterable<dynamic>?; } catch (_) {
              try { rawList = unitDyn.contents as Iterable<dynamic>?; } catch (_) { rawList = null; }
            }
          }
        }
      }

      if (rawList != null) {
        for (var item in rawList) {
          try {
            final String eng = item.englishText ?? item.english ?? '';
            final String vie = item.vietnameseText ?? item.vietnamese ?? '';
            if (eng.isNotEmpty) {
              loadedPool.add({
                'sentence': eng.trim(),
                'translation': vie.isNotEmpty ? vie.trim() : 'Luyện tập cấu trúc phản xạ',
              });
            }
          } catch (_) {}
        }
      }

      // 2. Nếu danh sách trích xuất chưa đủ phong phú, phân tách từ các đoạn văn bản dài của Unit
      if (loadedPool.length < 10) {
        List<String> rawTexts = [];
        try { if (unitDyn.storyText != null) rawTexts.add(unitDyn.storyText.toString()); } catch (_) {}
        try { if (unitDyn.fullStory != null) rawTexts.add(unitDyn.fullStory.toString()); } catch (_) {}
        try { if (unitDyn.description != null) rawTexts.add(unitDyn.description.toString()); } catch (_) {}

        for (var text in rawTexts) {
          // Sử dụng phương thức split chuẩn trên String với biểu thức chính quy (RegExp)
          final sentences = text.split(RegExp(r'(?<=[.!?])\s+'));
          for (var s in sentences) {
            // Sử dụng phương thức replaceAll chuẩn trên String
            final cleaned = s.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
            if (cleaned.length > 5) {
              loadedPool.add({
                'sentence': cleaned,
                'translation': 'Nội dung cốt truyện phản xạ',
              });
            }
          }
        }
      }
    } catch (_) {}

    // 3. Đảm bảo luôn lấy chính xác đủ bộ 20 câu hỏi thử thách
    _quizPool = [];
    int safetyCounter = 0;
    while (_quizPool.length < 20 && loadedPool.isNotEmpty && safetyCounter < 100) {
      for (var item in loadedPool) {
        if (_quizPool.length < 20) {
          _quizPool.add(Map.from(item));
        }
      }
      safetyCounter++;
    }

    // Dự phòng an toàn tuyệt đối nếu Unit trống
    if (_quizPool.isEmpty) {
      _quizPool = [
        {'sentence': 'Carlos bought a new car', 'translation': 'Carlos đã mua một chiếc xe mới'},
        {'sentence': 'It was a very expensive car', 'translation': 'Đó là một chiếc xe rất đắt tiền'},
        {'sentence': 'While driving down the street', 'translation': 'Trong khi đang lái xe trên phố'},
        {'sentence': 'Carlos saw a girl on a bicycle', 'translation': 'Carlos nhìn thấy một cô gái đi xe đạp'},
      ];
    }

    _quizPool.shuffle();
    if (_quizPool.length > 20) {
      _quizPool = _quizPool.sublist(0, 20);
    }

    _initCurrentQuestion();
  }

  void _initCurrentQuestion() {
    if (_currentIndex >= _quizPool.length) {
      _finishQuiz();
      return;
    }

    final currentItem = _quizPool[_currentIndex];
    final sentence = currentItem['sentence']!;
    
    final rawWords = sentence.replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    _shuffledWords = List.from(rawWords)..shuffle();
    _selectedWords.clear();
    _isCorrectAnswer = null;

    _startTimer();
    setState(() {});
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _timeLeft = _maxTimePerQuestion;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
        });
      } else {
        _timer?.cancel();
        _handleTimeOut();
      }
    });
  }

  void _handleTimeOut() {
    HapticService.error();
    setState(() {
      _isCorrectAnswer = false;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _currentIndex++;
        _initCurrentQuestion();
      });
    });
  }

  void _onWordTap(String word, bool fromSelected) {
    HapticRhythmEngine.playWordStressPattern(word);

    setState(() {
      if (fromSelected) {
        _selectedWords.remove(word);
        _shuffledWords.add(word);
      } else {
        _shuffledWords.remove(word);
        _selectedWords.add(word);
      }
    });
  }

  void _checkAnswer() {
    _timer?.cancel();
    final currentItem = _quizPool[_currentIndex];
    final originalWords = currentItem['sentence']!.replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    
    bool isMatch = _selectedWords.length == originalWords.length;
    if (isMatch) {
      for (int i = 0; i < originalWords.length; i++) {
        if (_selectedWords[i].toLowerCase() != originalWords[i].toLowerCase()) {
          isMatch = false;
          break;
        }
      }
    }

    if (isMatch) {
      HapticService.success();
      _score += 10;
    } else {
      HapticService.error();
    }

    setState(() {
      _isCorrectAnswer = isMatch;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _currentIndex++;
        _initCurrentQuestion();
      });
    });
  }

  Future<void> _finishQuiz() async {
    _timer?.cancel();

    final earnedXp = _score + 50; 
    await ProgressService.addXp(earnedXp);
    
    final String unitIdToComplete = widget.unit?.id ?? 'unit_01';
    final String unitTitle = widget.unit?.title ?? 'Unit 1: A Kiss';
    await ProgressService.completeUnit(currentUnitId: unitIdToComplete);

    if (!mounted) return;

    final result = await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CelebrationScreen(
          earnedXp: earnedXp,
          correctScore: _score,
          unitTitle: unitTitle,
        ),
      ),
    );

    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _quizPool.isNotEmpty ? _quizPool[_currentIndex < _quizPool.length ? _currentIndex : 0] : {'sentence': '', 'translation': ''};
    final double progress = (_currentIndex + 1) / _quizPool.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: const Color(0xFFE5E5E5),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF58CC02)),
                  minHeight: 10,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              "${_currentIndex + 1}/${_quizPool.length}",
              style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 14, color: const Color(0xFF888888)),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "SẮP XẾP CẤU TRÚC CÂU:",
                    style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF888888), letterSpacing: 0.8),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.timer_rounded, color: Color(0xFFFF9600), size: 18),
                      const SizedBox(width: 4),
                      Text(
                        "$_timeLeft s",
                        style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFFFF9600)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E5E5), width: 1.2),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))],
                ),
                child: Text(
                  currentItem['translation']!,
                  style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF2B2B2B)),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isCorrectAnswer == null
                        ? Colors.white
                        : (_isCorrectAnswer! ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE)),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _isCorrectAnswer == null
                          ? const Color(0xFFCBD5E1)
                          : (_isCorrectAnswer! ? const Color(0xFF58CC02) : const TypeColorFallback()),
                      width: 2,
                    ),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedWords.map((word) {
                      return ActionChip(
                        backgroundColor: const Color(0xFF1CB0F6),
                        label: Text(
                          word,
                          style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        onPressed: () => _onWordTap(word, true),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _shuffledWords.map((word) {
                      return ActionChip(
                        backgroundColor: Colors.white,
                        elevation: 1,
                        label: Text(
                          word,
                          style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF2B2B2B)),
                        ),
                        onPressed: () => _onWordTap(word, false),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58CC02),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: _selectedWords.isEmpty ? null : _checkAnswer,
                  child: Text("KIỂM TRA CÂU", style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TypeColorFallback extends Color {
  const TypeColorFallback() : super(0xFFFF4B4B);
}