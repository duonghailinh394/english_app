import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';

class DailyChallengeWidget extends StatefulWidget {
  final VoidCallback onChallengeCompleted;

  const DailyChallengeWidget({
    super.key,
    required this.onChallengeCompleted,
  });

  @override
  State<DailyChallengeWidget> createState() => _DailyChallengeWidgetState();
}

class _DailyChallengeWidgetState extends State<DailyChallengeWidget> {
  bool _isCompleted = false;
  int _streak = 1;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    await ProgressService.init();
    if (mounted) {
      setState(() {
        _isCompleted = ProgressService.isDailyChallengeCompleted();
        _streak = ProgressService.getStreak();
      });
    }
  }

  Future<void> _claimReward() async {
    if (_isCompleted) return;

    HapticService.success();
    await ProgressService.completeDailyChallenge();
    await ProgressService.addXp(50); // Thưởng nóng 50 XP

    if (!mounted) return;

    setState(() {
      _isCompleted = true;
    });

    widget.onChallengeCompleted();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("🎉 Nhận thành công +50 XP thưởng thử thách ngày!", style: GoogleFonts.nunito(fontWeight: FontWeight.w900)),
        backgroundColor: const Color(0xFF58CC02),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _isCompleted ? const Color(0xFF86EFAC) : const Color(0xFFFFCC80),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05), // Sửa lỗi cú pháp shadow chuẩn Flutter
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isCompleted ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isCompleted ? Icons.verified_rounded : Icons.local_fire_department_rounded,
              color: _isCompleted ? const Color(0xFF58CC02) : const Color(0xFFFF9600),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "THỬ THÁCH HẰNG NGÀY",
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF888888),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "🔥 Streak $_streak",
                        style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFFE65100)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isCompleted ? "Đã hoàn thành xuất sắc hôm nay!" : "Hoàn thành 1 bài tập phản xạ tốc độ",
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF2B2B2B),
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _isCompleted ? 1.0 : 0.5,
                  backgroundColor: const Color(0xFFE5E5E5),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _isCompleted ? const Color(0xFF58CC02) : const Color(0xFFFF9600),
                  ),
                  minHeight: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (!_isCompleted)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9600),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                elevation: 0,
              ),
              onPressed: _claimReward,
              child: Text(
                "+50 XP",
                style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900),
              ),
            ),
        ],
      ),
    );
  }
}