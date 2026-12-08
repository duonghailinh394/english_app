import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart'; // ⭐ Import Model chuẩn chứa VocabItem
import 'package:english_app/features/lesson/data/unit_01_data.dart';

class ReflexRescueScreen extends StatefulWidget {
  final List<VocabItem> rescuedVocabs;
  final VoidCallback onRescueCompleted;

  const ReflexRescueScreen({
    super.key,
    required this.rescuedVocabs,
    required this.onRescueCompleted,
  });

  @override
  State<ReflexRescueScreen> createState() => _ReflexRescueScreenState();
}

class _ReflexRescueScreenState extends State<ReflexRescueScreen> {
  int _currentIndex = 0;
  int _timeLeft = 15;
  Timer? _quizTimer;
  bool _answeredCorrectly = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _quizTimer?.cancel();
    setState(() {
      _timeLeft = 15;
      _answeredCorrectly = false;
    });

    _quizTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "⏳ Hết thời gian! Chuyển sang từ tiếp theo.",
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFFF4B4B),
        duration: const Duration(seconds: 1),
      ),
    );
    _nextVocab();
  }

  void _checkAnswer(VocabItem selected, VocabItem target) {
    _quizTimer?.cancel();
    if (selected.id == target.id) {
      HapticService.success();
      setState(() => _answeredCorrectly = true);

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) _nextVocab();
      });
    } else {
      HapticService.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "❌ Chưa chính xác. Hãy cố lên!",
            style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFFFF4B4B),
          duration: const Duration(milliseconds: 800),
        ),
      );
      _startTimer();
    }
  }

  void _nextVocab() {
    if (_currentIndex < widget.rescuedVocabs.length - 1) {
      setState(() => _currentIndex++);
      _startTimer();
    } else {
      widget.onRescueCompleted();
    }
  }

  @override
  void dispose() {
    _quizTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 🛡️ Chốt chặn an toàn chống lỗi truy cập danh sách rỗng
    if (widget.rescuedVocabs.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline_rounded,
                    size: 64, color: Color(0xFF58CC02)),
                const SizedBox(height: 16),
                Text(
                  "Không có từ vựng nào cần giải cứu!",
                  style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF2B2B2B)),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58CC02),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: widget.onRescueCompleted,
                  child: Text(
                    "Hoàn thành",
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentVocab = widget.rescuedVocabs[_currentIndex];
    final options = List<VocabItem>.from(unit01VocabList)
      ..removeWhere((v) => v.id == currentVocab.id);
    options.shuffle();
    final quizOptions = (options.take(3).toList()..add(currentVocab))..shuffle();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "🛡️ REFLEX RESCUE QUIZ",
              style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFFF9600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEE58).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "⏳ 0:${_timeLeft.toString().padLeft(2, '0')}",
                style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFE65100)),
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
            Text(
              "Giải cứu từ vựng (${_currentIndex + 1}/${widget.rescuedVocabs.length}):",
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF888888)),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 3))
                ],
              ),
              child: Column(
                children: [
                  Text(
                    currentVocab.definition,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF2B2B2B)),
                  ),
                  const SizedBox(height: 10),
                  // ⭐ Đã cập nhật: Sử dụng đúng trường sentence từ Model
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
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                itemCount: quizOptions.length,
                itemBuilder: (context, index) {
                  final option = quizOptions[index];
                  final bool isTarget = option.id == currentVocab.id;
                  final bool showResult = _answeredCorrectly && isTarget;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _answeredCorrectly
                          ? null
                          : () => _checkAnswer(option, currentVocab),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: showResult
                              ? const Color(0xFFE8F5E9)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: showResult
                                ? const Color(0xFF58CC02)
                                : const Color(0xFFE0E0E0),
                            width: showResult ? 2 : 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              option.word,
                              style: GoogleFonts.nunito(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: showResult
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFF333333),
                              ),
                            ),
                            if (showResult)
                              const Icon(Icons.check_circle_rounded,
                                  color: Color(0xFF58CC02)),
                          ],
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