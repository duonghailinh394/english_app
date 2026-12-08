import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  int _userXp = 0;
  int _userStreak = 1;
  int _savedVocabCount = 0;
  
  final double _avgLatencySeconds = 1.18;
  final int _nativeInstinctCount = 68;
  final int _fluentReflexCount = 29;
  final int _hesitantCount = 8;

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    await ProgressService.init();
    if (mounted) {
      setState(() {
        _userXp = ProgressService.getXp();
        _userStreak = ProgressService.getStreak();
        _savedVocabCount = ProgressService.getSavedVocabIds().length;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalAnswers = _nativeInstinctCount + _fluentReflexCount + _hesitantCount;
    final double nativePercent = totalAnswers > 0 ? _nativeInstinctCount / totalAnswers : 0.0;
    final double fluentPercent = totalAnswers > 0 ? _fluentReflexCount / totalAnswers : 0.0;
    final double hesitantPercent = totalAnswers > 0 ? _hesitantCount / totalAnswers : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4B4B4B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "📊 REFLEX ANALYTICS",
          style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        physics: const BouncingScrollPhysics(),
        children: [
          // 1. THẺ CHỈ SỐ VẬN TỐC TRUNG BÌNH (VELOCITY HERO CARD)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF58CC02), Color(0xFF46A302)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [BoxShadow(color: Color(0x3358CC02), blurRadius: 12, offset: Offset(0, 6))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "TỐC ĐỘ PHẢN XẠ TRUNG BÌNH",
                        style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white70, letterSpacing: 1),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            "$_avgLatencySeconds",
                            style: GoogleFonts.nunito(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "giây / câu",
                            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "⚡ Đạt chuẩn Phản X xạ Bản Xứ (Native Instinct)",
                          style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.speed_rounded, color: Colors.white, size: 56),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. LƯỚI THỐNG KÊ TỔNG QUAN (METRICS GRID)
          Row(
            children: [
              Expanded(
                child: _buildMetricBox(
                  title: "Tổng Reflex XP",
                  value: "$_userXp",
                  icon: Icons.military_tech_rounded,
                  color: const Color(0xFF1CB0F6),
                  onTap: () => HapticService.selection(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildMetricBox(
                  title: "Chuỗi Streak",
                  value: "$_userStreak ngày",
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFFF9600),
                  onTap: () => HapticService.selection(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildMetricBox(
                  title: "Từ trong Vault",
                  value: "$_savedVocabCount từ",
                  icon: Icons.bookmark_added_rounded,
                  color: const Color(0xFF9C27B0),
                  onTap: () => HapticService.selection(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 3. PHÂN TÍCH ĐẲNG CẤP PHẢN XẠ (TIER DISTRIBUTION BREAKDOWN)
          Text(
            "PHÂN TÍCH ĐẲNG CẤP PHẢN XẠ THẦN KINH",
            style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF888888), letterSpacing: 0.8),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 1.2),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: Column(
              children: [
                _buildTierBar(
                  label: "⚡ Native Instinct (< 1.2s)",
                  count: _nativeInstinctCount,
                  percent: nativePercent,
                  color: const Color(0xFFFFB300),
                ),
                const SizedBox(height: 14),
                _buildTierBar(
                  label: "🎯 Fluent Reflex (1.2s - 2.5s)",
                  count: _fluentReflexCount,
                  percent: fluentPercent,
                  color: const Color(0xFF58CC02),
                ),
                const SizedBox(height: 14),
                _buildTierBar(
                  label: "⏳ Hesitant (> 2.5s - Còn dịch)",
                  count: _hesitantCount,
                  percent: hesitantPercent,
                  color: const Color(0xFFFF4B4B),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBox({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E5E5), width: 1.2),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTierBar({
    required String label,
    required int count,
    required double percent,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF4B4B4B)),
            ),
            Text(
              "$count câu (${(percent * 100).toStringAsFixed(0)}%)",
              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: percent,
            backgroundColor: const Color(0xFFF0F2F5),
            color: color,
            minHeight: 10,
          ),
        ),
      ],
    );
  }
}