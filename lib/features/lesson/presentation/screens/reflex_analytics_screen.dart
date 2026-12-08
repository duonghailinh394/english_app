import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/features/lesson/data/unit_01_data.dart';
import 'package:english_app/features/lesson/data/unit_02_data.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';
import 'package:english_app/features/lesson/presentation/screens/interactive_story_screen.dart';

class ReflexAnalyticsScreen extends StatefulWidget {
  const ReflexAnalyticsScreen({super.key});

  @override
  State<ReflexAnalyticsScreen> createState() => _ReflexAnalyticsScreenState();
}

class _ReflexAnalyticsScreenState extends State<ReflexAnalyticsScreen> {
  int _totalXp = 0;
  int _streak = 1;
  int _vaultCount = 0;

  int _todayTotalMinutes = 0;
  int _todayMsMinutes = 0;

  int _u1QualifiedDays = 0;
  int _u2QualifiedDays = 0;

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    await ProgressService.init();

    if (mounted) {
      final int u1Days = ProgressService.getQualifiedDaysCount('unit_01');
      final int u2Days = ProgressService.getQualifiedDaysCount('unit_02_bubbas_food');
      final int rawStreak = ProgressService.getStreak();

      // Đồng bộ Streak thông minh: Streak thực tế không thể nhỏ hơn số ngày đã đạt chuẩn của bài học
      final int maxQualifiedDays = u1Days > u2Days ? u1Days : u2Days;
      final int effectiveStreak = rawStreak > maxQualifiedDays ? rawStreak : (maxQualifiedDays > 0 ? maxQualifiedDays : 1);

      final int u1TotalSec = ProgressService.getTodayTotalSeconds('unit_01');
      final int u2TotalSec = ProgressService.getTodayTotalSeconds('unit_02_bubbas_food');
      final int u1MsSec = ProgressService.getTodayMiniStorySeconds('unit_01');
      final int u2MsSec = ProgressService.getTodayMiniStorySeconds('unit_02_bubbas_food');

      setState(() {
        _totalXp = ProgressService.getXp();
        _streak = effectiveStreak;
        _vaultCount = ProgressService.getSavedVocabIds().length;

        _u1QualifiedDays = u1Days;
        _u2QualifiedDays = u2Days;

        _todayTotalMinutes = (u1TotalSec + u2TotalSec) ~/ 60;
        _todayMsMinutes = (u1MsSec + u2MsSec) ~/ 60;
      });
    }
  }

  String _getRankTitle(int xp) {
    if (xp >= 5000) return "Bậc Thầy Tiềm Thức (Master)";
    if (xp >= 2000) return "Chiến Binh Phản Xạ (Advanced)";
    if (xp >= 800) return "Người Nghe Tích Cực (Intermediate)";
    return "Mầm Non Phản Xạ (Beginner)";
  }

  void _openReflexVaultModal() {
    HapticService.selection();

    final List<dynamic> allSystemVocabs = [
      ...unit01VocabList,
      ...Unit02BubbaRepository.unit02VocabList,
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (vaultContext, setVaultState) {
            final savedIds = ProgressService.getSavedVocabIds();
            final savedVocabs = allSystemVocabs
                .where((v) => savedIds.contains(v.id))
                .toList();

            return Container(
              height: MediaQuery.of(vaultContext).size.height * 0.75,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [
                  BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.bookmark_added_rounded,
                                  color: Color(0xFFFF9600), size: 24),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "KHO TỪ VỰNG PHẢN XẠ",
                                    style: GoogleFonts.nunito(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFF2B2B2B)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    "${savedVocabs.length} từ cần biến thành phản xạ",
                                    style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF888888)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF666666)),
                        onPressed: () => Navigator.pop(vaultContext),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: Color(0xFFE5E5E5)),
                  Expanded(
                    child: savedVocabs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.star_outline_rounded,
                                    size: 60, color: Color(0xFFCCCCCC)),
                                const SizedBox(height: 10),
                                Text(
                                  "Kho từ vựng đang trống!",
                                  style: GoogleFonts.nunito(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF777777)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Chạm vào từ mới ở bài đọc Story và bấm ⭐\nđể lưu từ vào đây luyện tập.",
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.nunito(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFAAAAAA)),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            itemCount: savedVocabs.length,
                            itemBuilder: (context, index) {
                              final item = savedVocabs[index];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        offset: Offset(0, 2))
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Text(
                                                item.word,
                                                style: GoogleFonts.nunito(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w900,
                                                    color: const Color(0xFF1CB0F6)),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  item.ipa,
                                                  style: GoogleFonts.nunito(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w700,
                                                      color: const Color(0xFF888888)),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: "Đã thuộc làu (Xóa khỏi kho)",
                                          icon: const Icon(
                                              Icons.check_circle_outline_rounded,
                                              color: Color(0xFF58CC02),
                                              size: 22),
                                          onPressed: () async {
                                            HapticService.selection();
                                            await ProgressService.removeSavedVocab(item.id);
                                            if (!vaultContext.mounted) return;
                                            setVaultState(() {});
                                            setState(() {
                                              _vaultCount = ProgressService.getSavedVocabIds().length;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                    Text(
                                      item.definition,
                                      style: GoogleFonts.nunito(
                                          fontSize: 13,
                                          height: 1.4,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF4B4B4B)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _navigateToLesson(LessonUnit unit) {
    HapticService.selection();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InteractiveStoryScreen(unit: unit)),
    ).then((_) => _loadAnalyticsData());
  }

  @override
  Widget build(BuildContext context) {
    final double totalProgress = (_todayTotalMinutes / 90).clamp(0.0, 1.0);
    final double msProgress = (_todayMsMinutes / 60).clamp(0.0, 1.0);
    final bool isTodayGoalReached = _todayTotalMinutes >= 90 && _todayMsMinutes >= 60;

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
          "THỐNG KÊ HỌC SÂU & TIẾN ĐỘ",
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF2B2B2B),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Làm mới số liệu",
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF555555)),
            onPressed: () {
              HapticService.selection();
              _loadAnalyticsData();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadAnalyticsData,
          color: const Color(0xFF1CB0F6),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              // 1. HERO BANNER: ĐẲNG CẤP & 3 CHỈ SỐ ĐỘNG
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1CB0F6), Color(0xFF0288D1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Color(0x330288D1), blurRadius: 12, offset: Offset(0, 6))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "HỆ THỐNG PHẢN XẠ TIỀM THỨC",
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const Icon(Icons.psychology_rounded, color: Colors.white, size: 28),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _getRankTitle(_totalXp),
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Nghe lặp đi lặp lại để biến ngôn ngữ thành phản xạ tự nhiên vô thức",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: Colors.white24, height: 1),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildHeroStatItem("🔥 Streak", "$_streak ngày", "Kỷ luật"),
                        Container(width: 1, height: 28, color: Colors.white24),
                        _buildHeroStatItem("⚡ Reflex XP", "$_totalXp", "Kinh nghiệm"),
                        Container(width: 1, height: 28, color: Colors.white24),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _openReflexVaultModal,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildHeroStatItem("⭐ Kho Vault", "$_vaultCount từ", "Chạm để mở"),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 12),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 2. THEO DÕI MỤC TIÊU HỌC SÂU TRONG NGÀY
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isTodayGoalReached
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isTodayGoalReached
                                ? Icons.check_circle_rounded
                                : Icons.timer_rounded,
                            color: isTodayGoalReached
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFFF9600),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "MỤC TIÊU HỌC SÂU HÔM NAY",
                                style: GoogleFonts.nunito(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF2B2B2B),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                isTodayGoalReached
                                    ? "Đã đạt chuẩn học sâu hôm nay! (+200 XP)"
                                    : "Cần đạt: 90p tổng & tối thiểu 60p Mini-Story",
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isTodayGoalReached
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFF888888),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildProgressBar(
                      title: "Tổng thời lượng nghe ngấm:",
                      current: _todayTotalMinutes,
                      target: 90,
                      progress: totalProgress,
                      activeColor: const Color(0xFF1CB0F6),
                    ),
                    const SizedBox(height: 14),
                    _buildProgressBar(
                      title: "Thời lượng nghe Mini-Story:",
                      current: _todayMsMinutes,
                      target: 60,
                      progress: msProgress,
                      activeColor: const Color(0xFFFF9600),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3. TIẾN ĐỘ CHU KỲ 7 NGÀY (CÓ LỐI TẮT MỞ BÀI HỌC VÀ CHỐNG TRÀN VIỀN)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E5F5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.calendar_month_rounded, color: Color(0xFF9C27B0), size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "TIẾN ĐỘ CHU KỲ 7 NGÀY / UNIT",
                                style: GoogleFonts.nunito(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF2B2B2B),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                "Hoàn thành đủ 7 ngày để mở khóa bài học kế tiếp",
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF888888),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _navigateToLesson(Unit01KissRepository.unit1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: _buildUnitCycleRow(
                          unitTitle: "Unit 01: A Kiss",
                          qualifiedDays: _u1QualifiedDays,
                          targetDays: 7,
                          isUnlocked: true,
                        ),
                      ),
                    ),
                    const Divider(height: 20, color: Color(0xFFEEEEEE)),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _u1QualifiedDays >= 7
                          ? () => _navigateToLesson(Unit02BubbaRepository.fullUnit2)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: _buildUnitCycleRow(
                          unitTitle: "Unit 02: Bubba's Food",
                          qualifiedDays: _u2QualifiedDays,
                          targetDays: 7,
                          isUnlocked: _u1QualifiedDays >= 7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 4. CHỈ DẪN SƯ PHẠM VỀ HỌC SÂU
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_rounded, color: Color(0xFF16A34A), size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "QUY TẮC HỌC SÂU (DEEP LEARNING):",
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF166534),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Bí quyết để nói tiếng Anh trôi chảy tự nhiên không nằm ở số lượng bài học, mà nằm ở sự lặp đi lặp lại đủ sâu. Nghe Mini-Story tối thiểu 60 phút mỗi ngày trong suốt 7 ngày để cấu trúc câu tự động đi vào tiềm thức!",
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF15803D),
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroStatItem(String label, String value, String sub) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Colors.white70,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildProgressBar({
    required String title,
    required int current,
    required int target,
    required double progress,
    required Color activeColor,
  }) {
    final bool isDone = current >= target;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF555555),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "$current / $target phút",
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: isDone ? const Color(0xFF58CC02) : activeColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: const Color(0xFFF0F2F5),
            valueColor: AlwaysStoppedAnimation<Color>(
              isDone ? const Color(0xFF58CC02) : activeColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnitCycleRow({
    required String unitTitle,
    required int qualifiedDays,
    required int targetDays,
    required bool isUnlocked,
  }) {
    final bool isDone = qualifiedDays >= targetDays;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: !isUnlocked
                ? const Color(0xFFEEEEEE)
                : (isDone ? const Color(0xFFFFF9C4) : const Color(0xFFE5F6FD)),
            shape: BoxShape.circle,
          ),
          child: Icon(
            !isUnlocked
                ? Icons.lock_rounded
                : (isDone ? Icons.emoji_events_rounded : Icons.headphones_rounded),
            color: !isUnlocked
                ? const Color(0xFFAFAFAF)
                : (isDone ? const Color(0xFFFFB300) : const Color(0xFF1CB0F6)),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                unitTitle,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: isUnlocked ? const Color(0xFF2B2B2B) : const Color(0xFFAFAFAF),
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                !isUnlocked
                    ? "Cần hoàn thành Unit 1 để mở khóa"
                    : (isDone ? "Đã làm chủ hoàn toàn chu kỳ học sâu!" : "Đang tích lũy chuỗi ngày nghe ngấm"),
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: !isUnlocked ? const Color(0xFFAFAFAF) : const Color(0xFF888888),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: !isUnlocked
                ? const Color(0xFFEEEEEE)
                : (isDone ? const Color(0xFFFFF3E0) : const Color(0xFFF0FDF4)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            isUnlocked ? "$qualifiedDays/$targetDays ngày" : "Khóa 🔒",
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: !isUnlocked
                  ? const Color(0xFFAFAFAF)
                  : (isDone ? const Color(0xFFE65100) : const Color(0xFF16A34A)),
            ),
          ),
        ),
      ],
    );
  }
}