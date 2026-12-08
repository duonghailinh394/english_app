import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';

class CelebrationScreen extends StatefulWidget {
  final int earnedXp;
  final int correctScore;
  final String unitTitle;

  const CelebrationScreen({
    super.key,
    required this.earnedXp,
    required this.correctScore,
    required this.unitTitle,
  });

  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    HapticService.success();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEB3B),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x33FFC107), blurRadius: 20, offset: Offset(0, 8)),
                    ],
                  ),
                  child: const Center(
                    child: Icon(Icons.emoji_events_rounded, color: Color(0xFFFF8F00), size: 60),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                "ĐỈNH CAO PHẢN XẠ! 🌟",
                style: GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Bạn đã chinh phục thành công chặng đường\n${widget.unitTitle}",
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF777777)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              
              // Bảng thống kê phần thưởng
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FA),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text("${widget.correctScore}", style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFF58CC02))),
                        const SizedBox(height: 2),
                        Text("Điểm chính xác", style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888))),
                      ],
                    ),
                    Container(width: 1, height: 40, color: const Color(0xFFDDDDDD)),
                    Column(
                      children: [
                        Text("+${widget.earnedXp} XP", style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6))),
                        const SizedBox(height: 2),
                        Text("Kinh nghiệm nhận", style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888))),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58CC02),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    HapticService.selection();
                    Navigator.pop(context, true);
                  },
                  child: Text("TIẾP TỤC HÀNH TRÌNH", style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}