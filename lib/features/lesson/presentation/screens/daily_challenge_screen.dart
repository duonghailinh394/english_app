import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart'; // ⭐ Bổ sung import Model chuẩn
import 'package:english_app/features/lesson/data/unit_01_data.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  List<VocabItem> _challengeItems = [];
  int _currentIndex = 0;
  int _timeLeft = 10;
  Timer? _sprintTimer;
  bool _isFinished = false;
  int? _selectedOptionIndex;
  int _score = 0;

  @override
  void initState() {
    super.initState();
    _prepareChallengeData();
  }

  void _prepareChallengeData() {
    final savedIds = ProgressService.getSavedVocabIds();
    var pool = unit01VocabList.where((v) => savedIds.contains(v.id)).toList();
    
    if (pool.length < 3) {
      pool = List<VocabItem>.from(unit01VocabList);
    }
    pool.shuffle();
    
    setState(() {
      _challengeItems = pool.take(3).toList();
    });

    _startTimer();
  }

  void _startTimer() {
    _sprintTimer?.cancel();
    setState(() {
      _timeLeft = 10;
      _selectedOptionIndex = null;
    });

    _sprintTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 1) {
        setState(() => _timeLeft--);
      } else {
        timer.cancel();
        _handleTimeOut();
      }
    });
  }

  void _handleTimeOut() {
    HapticService.error();
    _nextQuestion();
  }

  void _checkAnswer(int optionIndex, VocabItem selected, VocabItem target) {
    _sprintTimer?.cancel();
    setState(() {
      _selectedOptionIndex = optionIndex;
    });

    if (selected.id == target.id) {
      HapticService.success();
      setState(() {
        _score++;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _nextQuestion();
      });
    } else {
      HapticService.error();
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _nextQuestion();
      });
    }
  }

  void _nextQuestion() {
    if (_currentIndex < _challengeItems.length - 1) {
      setState(() => _currentIndex++);
      _startTimer();
    } else {
      _finishSprint();
    }
  }

  Future<void> _finishSprint() async {
    _sprintTimer?.cancel();
    setState(() => _isFinished = true);
    await ProgressService.completeDailyChallenge();
    HapticService.success();
  }

  @override
  void dispose() {
    _sprintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_challengeItems.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_isFinished) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(color: Color(0xFFFFF9C4), shape: BoxShape.circle),
                child: const Icon(Icons.military_tech_rounded, color: Color(0xFFFFB300), size: 68),
              ),
              const SizedBox(height: 20),
              Text(
                "HOÀN THÀNH SPRINT! 🚀",
                style: GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
              ),
              const SizedBox(height: 8),
              Text(
                "Bạn đã đúng $_score/${_challengeItems.length} câu hỏi phản xạ.\nNhận trọn vẹn +50 XP vào quỹ Reflex XP!",
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF666666)),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58CC02),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text("Trở về Trang Chủ 🏠", style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentVocab = _challengeItems[_currentIndex];
    final options = List<VocabItem>.from(unit01VocabList)
      ..removeWhere((v) => v.id == currentVocab.id);
    options.shuffle();
    final quizOptions = (options.take(3).toList()..add(currentVocab))..shuffle();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF4B4B4B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "⚡ DAILY REFLEX SPRINT",
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFFFF9600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEE58).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "⏳ 0:${_timeLeft.toString().padLeft(2, '0')}",
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFFE65100)),
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _challengeItems.length,
              backgroundColor: const Color(0xFFE5E5E5),
              color: const Color(0xFFFF9600),
              minHeight: 6,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 24),
            Text(
              "Thử thách câu hỏi ${_currentIndex + 1}/${_challengeItems.length}:",
              style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF888888)),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: Column(
                children: [
                  Text(
                    currentVocab.definition,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                  ),
                  const SizedBox(height: 8),
                  // ⭐ ĐÃ ĐỒNG BỘ: Sử dụng chuẩn trường sentence lấy từ Story
                  Text(
                    "\"${currentVocab.sentence}\"",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: quizOptions.length,
                itemBuilder: (context, index) {
                  final option = quizOptions[index];
                  final bool isSelected = _selectedOptionIndex == index;
                  final bool isCorrectTarget = option.id == currentVocab.id;

                  Color itemColor = Colors.white;
                  Color borderColor = const Color(0xFFE0E0E0);
                  if (_selectedOptionIndex != null) {
                    if (isCorrectTarget) {
                      itemColor = const Color(0xFFE8F5E9);
                      borderColor = const Color(0xFF58CC02);
                    } else if (isSelected) {
                      itemColor = const Color(0xFFFFEBEE);
                      borderColor = const Color(0xFFFF4B4B);
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _selectedOptionIndex != null ? null : () => _checkAnswer(index, option, currentVocab),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: itemColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 1.5),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                        ),
                        child: Text(
                          option.word,
                          style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF333333)),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}