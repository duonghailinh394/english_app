import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';
import 'package:english_app/features/lesson/domain/models/effortless_rule_model.dart';
import 'package:english_app/features/lesson/presentation/screens/interactive_story_screen.dart';
import 'package:english_app/features/lesson/presentation/screens/reflex_analytics_screen.dart';
import 'package:english_app/features/lesson/presentation/screens/daily_challenge_screen.dart';
import 'package:english_app/features/lesson/presentation/screens/quiz_screen.dart';
import 'package:english_app/features/lesson/presentation/screens/rules_coach_screen.dart';
import 'package:english_app/features/lesson/data/unit_01_data.dart';
import 'package:english_app/features/lesson/data/unit_02_data.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _userXp = 0;
  int _userStreak = 1;
  int _userHearts = 5;
  int _savedVocabCount = 0;
  int _bookmarkedCuesCount = 0;
  List<String> _bookmarkedCueIds = [];
  bool _isDailyCompleted = false;

  late List<LessonUnit> _units;

  @override
  void initState() {
    super.initState();
    _units = _buildRoadmapWithStrictLock();
    _loadUserProgress();
  }

  List<LessonUnit> _buildRoadmapWithStrictLock() {
    final rawUnits = [
      Unit01KissRepository.unit1,
      Unit02BubbaRepository.fullUnit2,
    ];

    final List<LessonUnit> evaluatedUnits = [];
    for (int i = 0; i < rawUnits.length; i++) {
      final unit = rawUnits[i];
      bool unlocked = false;

      if (i == 0) {
        unlocked = true;
      } else {
        final prevUnit = rawUnits[i - 1];
        final prevQualifiedDays = ProgressService.getQualifiedDaysCount(prevUnit.id);
        unlocked = prevQualifiedDays >= ProgressService.minRequiredDays;
      }

      evaluatedUnits.add(unit.copyWith(isUnlocked: unlocked));
    }
    return evaluatedUnits;
  }

  // ⭐ ĐỒNG BỘ DỮ LIỆU CHUẨN XÁC VỚI NGUỒN SỰ THẬT TỪ PROGRESS SERVICE
  Future<void> _loadUserProgress() async {
    await ProgressService.init();
    final prefs = await SharedPreferences.getInstance();
    final savedCues = prefs.getStringList('bookmarked_cues') ?? [];

    if (mounted) {
      setState(() {
        _userXp = ProgressService.getXp();
        _userStreak = ProgressService.getStreak(); // Luôn nhận giá trị 2 đồng bộ
        _userHearts = ProgressService.getHearts();
        _savedVocabCount = ProgressService.getSavedVocabIds().length;
        _bookmarkedCueIds = savedCues;
        _bookmarkedCuesCount = savedCues.length;
        _isDailyCompleted = ProgressService.isDailyChallengeCompleted();
        _units = _buildRoadmapWithStrictLock();
      });
    }
  }

  List<ReflexCue> _getAllRoadmapCues() {
    final List<ReflexCue> cues = [];
    for (var u in _units) {
      if (u.hasMiniStory) {
        for (var track in u.miniStories) {
          cues.addAll(track.cues);
        }
      }
    }
    return cues;
  }

  String _getVaultSubtitle() {
    if (_savedVocabCount > 0 && _bookmarkedCuesCount > 0) {
      return "$_savedVocabCount từ vựng • $_bookmarkedCuesCount câu hỏi cần ôn";
    } else if (_savedVocabCount > 0) {
      return "$_savedVocabCount từ vựng đang lưu trong kho";
    } else if (_bookmarkedCuesCount > 0) {
      return "$_bookmarkedCuesCount câu hỏi phản xạ cần ôn";
    } else {
      return "Chưa có mục nào được lưu trong kho";
    }
  }

  EffortlessRule get _todaysWisdom {
    final int dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    return EffortlessRule.allRules[dayOfYear % EffortlessRule.allRules.length];
  }

  void _openRulesCoach() {
    HapticService.selection();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RulesCoachScreen()),
    );
  }

  void _startDailyChallenge() {
    HapticService.selection();

    if (_isDailyCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "✨ Bạn đã hoàn thành thử thách hôm nay rồi! Hãy quay lại vào ngày mai nhé.",
            style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF1CB0F6),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DailyChallengeScreen()),
    ).then((completed) {
      if (completed == true) {
        _loadUserProgress();
      }
    });
  }

  void _openGlobalReflexVaultModal() {
    HapticService.selection();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return DefaultTabController(
          length: 2,
          child: StatefulBuilder(
            builder: (vaultContext, setVaultState) {
              final savedIds = ProgressService.getSavedVocabIds();
              final allVocabs = [
                ...unit01VocabList,
                ...Unit02BubbaRepository.unit02VocabList,
              ];
              final savedVocabs = allVocabs.where((v) => savedIds.contains(v.id)).toList();
              final allCues = _getAllRoadmapCues();
              final bookmarkedCues = allCues.where((c) => _bookmarkedCueIds.contains(c.id)).toList();

              return Container(
                height: MediaQuery.of(context).size.height * 0.8,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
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
                                child: const Icon(Icons.bolt_rounded, color: Color(0xFFFF9600), size: 24),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "KHO LƯU TRỮ PHẢN XẠ (VAULT)",
                                      style: GoogleFonts.nunito(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFF2B2B2B),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                    Text(
                                      "Tổng hợp từ vựng & câu hỏi cần ôn tập",
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF888888),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Color(0xFF666666)),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F2F5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TabBar(
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          color: const Color(0xFFFF9600),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: const Color(0xFF666666),
                        labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 13),
                        tabs: [
                          Tab(text: "⭐ Từ Vựng (${savedVocabs.length})"),
                          Tab(text: "⚡ Câu Phản Xạ (${bookmarkedCues.length})"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        children: [
                          savedVocabs.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.star_outline_rounded, size: 54, color: Color(0xFFCCCCCC)),
                                      const SizedBox(height: 10),
                                      Text(
                                        "Kho từ vựng đang trống!",
                                        style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF777777)),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "Chạm vào từ mới trong bài đọc và bấm ⭐\nđể lưu từ vào đây luyện tập.",
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFFAAAAAA)),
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
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF9FAFB),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: const Color(0xFFE5E7EB)),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        item.word,
                                                        style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6)),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      item.ipa,
                                                      style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.definition,
                                                  style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF4B4B4B)),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: "Bỏ lưu từ vựng",
                                            icon: const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 26),
                                            onPressed: () async {
                                              HapticService.selection();
                                              await ProgressService.removeSavedVocab(item.id);
                                              setVaultState(() {});
                                              _loadUserProgress();
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                          Column(
                            children: [
                              if (bookmarkedCues.isNotEmpty) ...[
                                SizedBox(
                                  width: double.infinity,
                                  height: 44,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFFF9600),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 0,
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded, size: 22),
                                    label: Text(
                                      "🎯 Luyện phản xạ các câu đã lưu (${bookmarkedCues.length} câu)",
                                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      HapticService.selection();
                                      final targetUnit = _units.firstWhere(
                                        (u) => u.miniStories.any((t) => t.cues.any((c) => _bookmarkedCueIds.contains(c.id))),
                                        orElse: () => _units.first,
                                      );
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => InteractiveStoryScreen(unit: targetUnit)),
                                      ).then((_) => _loadUserProgress());
                                    },
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Expanded(
                                child: bookmarkedCues.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.bookmark_border_rounded, size: 54, color: Color(0xFFCCCCCC)),
                                            const SizedBox(height: 10),
                                            Text(
                                              "Chưa có câu phản xạ nào được lưu!",
                                              style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF777777)),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              "Bấm vào biểu tượng ⭐ trên thẻ câu hỏi Mini-Story\nđể lưu các câu phản xạ chưa nghe rõ vào đây.",
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFFAAAAAA)),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: bookmarkedCues.length,
                                        itemBuilder: (context, index) {
                                          final cue = bookmarkedCues[index];
                                          return Container(
                                            margin: const EdgeInsets.only(bottom: 10),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF9FAFB),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(color: const Color(0xFFE5E7EB)),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        cue.questionText,
                                                        style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6)),
                                                      ),
                                                    ),
                                                    IconButton(
                                                      tooltip: "Đã nghe rõ (Xóa khỏi kho)",
                                                      icon: const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 26),
                                                      onPressed: () async {
                                                        HapticService.selection();
                                                        final prefs = await SharedPreferences.getInstance();
                                                        _bookmarkedCueIds.remove(cue.id);
                                                        await prefs.setStringList('bookmarked_cues', _bookmarkedCueIds);
                                                        setVaultState(() {});
                                                        _loadUserProgress();
                                                      },
                                                    ),
                                                  ],
                                                ),
                                                Text(
                                                  "Đáp án: ${cue.sampleAnswer}",
                                                  style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF4B4B4B)),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showHeartRefillModal() {
    HapticService.selection();
    final int minutesLeft = ProgressService.getMinutesToNextHeart();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -4))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.favorite_rounded, color: Color(0xFFFF4B4B), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "TRẠM HỒI SINH TRÁI TIM ❤️",
                          style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _userHearts >= 5 ? "Sinh mạng đang đầy tuyệt đối!" : "Hồi 1 tim sau mỗi 30 phút",
                          style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FA),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text("$_userHearts / 5", style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFFFF4B4B))),
                        Text("Trái tim hiện tại", style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF888888))),
                      ],
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFFDDDDDD)),
                    Column(
                      children: [
                        Text(_userHearts >= 5 ? "Đầy" : "$minutesLeft phút", style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6))),
                        Text("Thời gian hồi tiếp", style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF888888))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4B4B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    HapticService.success();
                    await ProgressService.refillHearts();
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!mounted) return;
                    _loadUserProgress();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("❤️ Đã nạp đầy 5 trái tim sinh mạng thành công!", style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                        backgroundColor: const Color(0xFF58CC02),
                      ),
                    );
                  },
                  child: Text("⚡ Nạp đầy ngay lập tức (Miễn phí)", style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showStreakRescueDialog() {
    final bool isPending = ProgressService.isStreakPendingRescue();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF9600), size: 28),
            const SizedBox(width: 8),
            Text("Bảo Hiểm Streak", style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 18)),
          ],
        ),
        content: Text(
          isPending
              ? "Bạn đã bỏ lỡ ngày hôm qua! Hãy dùng ngay 500 XP để khôi phục lại chuỗi ngọn lửa thần tốc của mình."
              : "Chuỗi Streak của bạn đang cháy rực rỡ! Học đều đặn mỗi ngày để bảo vệ ngọn lửa này nhé.",
          style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF555555)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Đóng", style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.grey)),
          ),
          if (isPending)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                final success = ProgressService.restoreStreakWithXp();
                Navigator.pop(ctx);
                if (success) {
                  HapticService.success();
                  _loadUserProgress();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("🔥 Khôi phục Streak thành công bằng 500 XP!", style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFF58CC02),
                    ),
                  );
                } else {
                  HapticService.error();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("❌ Bạn cần tối thiểu 500 XP để đổi Streak!", style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFFFF4B4B),
                    ),
                  );
                }
              },
              child: Text("Đổi 500 XP", style: GoogleFonts.nunito(fontWeight: FontWeight.w900, color: Colors.white)),
            ),
        ],
      ),
    );
  }

  void _showUnitModesBottomSheet(LessonUnit unit, int index) {
    if (!unit.isUnlocked) {
      HapticService.error();
      final prevUnit = _units[index - 1];
      final prevDays = ProgressService.getQualifiedDaysCount(prevUnit.id);

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.lock_rounded, color: Color(0xFFFF4B4B), size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "CHƯA MỞ KHÓA BÀI MỚI",
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 17, color: const Color(0xFF2B2B2B)),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Để biến tiếng Anh thành phản xạ vô thức theo nguyên lý Effortless English, bạn cần hoàn thành tối thiểu 7 ngày học sâu ở bài trước.",
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF555555), height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "TIẾN ĐỘ ${prevUnit.title.toUpperCase()}:",
                      style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF888888)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$prevDays / 7 ngày đạt chuẩn (90p tổng + 60p Mini-Story)",
                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900, color: const Color(0xFFFF9600)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1CB0F6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: Text("Tôi hiểu rồi", style: GoogleFonts.nunito(fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ],
        ),
      );
      return;
    }

    HapticService.selection();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -4))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5F6FD),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_stories_rounded, color: Color(0xFF1CB0F6), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.title,
                          style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          unit.subtitle,
                          style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                "CHỌN CHẾ ĐỘ RÈN LUYỆN PHẢN XẠ:",
                style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF888888), letterSpacing: 0.5),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.pop(ctx);
                  HapticService.selection();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => InteractiveStoryScreen(unit: unit)),
                  ).then((_) => _loadUserProgress());
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F9FA),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.headphones_rounded, color: Color(0xFF1CB0F6), size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Luyện Nghe & Nói Phản Xạ",
                              style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Lắng nghe thầy A.J. hỏi và đáp tự nhiên",
                              style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF666666)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF888888)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.pop(ctx);
                  HapticService.selection();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const QuizScreen()),
                  ).then((_) => _loadUserProgress());
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFEF08A), width: 1.2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.bolt_rounded, color: Color(0xFFFF9600), size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Ghép Câu Phản Xạ 15s",
                              style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Sắp xếp cấu trúc từ vựng, motor A55 gõ nhịp trọng âm",
                              style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF666666)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF888888)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isStreakPending = ProgressService.isStreakPendingRescue();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black12,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () {
                HapticService.selection();
                _showStreakRescueDialog();
              },
              child: Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: isStreakPending ? const Color(0xFFEF5350) : const Color(0xFFFF9600),
                    size: 26,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "$_userStreak",
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: isStreakPending ? const Color(0xFFEF5350) : const Color(0xFFFF9600),
                    ),
                  ),
                  if (isStreakPending) ...[
                    const SizedBox(width: 2),
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF5350), size: 14),
                  ]
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticService.selection();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReflexAnalyticsScreen()),
                ).then((_) => _loadUserProgress());
              },
              child: Row(
                children: [
                  const Icon(Icons.bolt_rounded, color: Color(0xFF1CB0F6), size: 26),
                  const SizedBox(width: 2),
                  Text(
                    "$_userXp XP",
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 15, color: const Color(0xFF1CB0F6)),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _showHeartRefillModal,
              child: Row(
                children: [
                  const Icon(Icons.favorite_rounded, color: Color(0xFFFF4B4B), size: 24),
                  const SizedBox(width: 4),
                  Text(
                    "$_userHearts",
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 15, color: const Color(0xFFFF4B4B)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          children: [
            // 1. BANNER CHÂM NGÔN 7 RULES COACH
            GestureDetector(
              onTap: _openRulesCoach,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(color: Color(0x447C3AED), blurRadius: 10, offset: Offset(0, 4))
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "7 RULES COACH • QUY TẮC #${_todaysWisdom.ruleNumber}",
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white70,
                              letterSpacing: 0.8,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _todaysWisdom.title,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 2. BANNER THỬ THÁCH HẰNG NGÀY
            GestureDetector(
              onTap: _startDailyChallenge,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: _isDailyCompleted
                      ? const LinearGradient(colors: [Color(0xFFE0E0E0), Color(0xFFBDBDBD)])
                      : const LinearGradient(
                          colors: [Color(0xFFFF9600), Color(0xFFFF6D00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: _isDailyCompleted
                      ? null
                      : const [BoxShadow(color: Color(0x44FF9600), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isDailyCompleted ? Icons.check_circle_rounded : Icons.local_fire_department_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isDailyCompleted ? "ĐÃ HOÀN THÀNH HÔM NAY" : "THỬ THÁCH HẰNG NGÀY (+50 XP)",
                            style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white70, letterSpacing: 0.8),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isDailyCompleted ? "Tuyệt vời! Hẹn gặp lại bạn vào ngày mai." : "Chạy nước rút 3 câu hỏi phản xạ tốc độ",
                            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (!_isDailyCompleted)
                      const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 3. KHO LƯU TRỮ PHẢN XẠ (VAULT)
            GestureDetector(
              onTap: _openGlobalReflexVaultModal,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E5E5), width: 1.2),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.bolt_rounded, color: Color(0xFFFF9600), size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "KHO LƯU TRỮ PHẢN XẠ (VAULT)",
                            style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF888888)),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _getVaultSubtitle(),
                            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF2B2B2B)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF888888)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // TIÊU ĐỀ LỘ TRÌNH
            Text(
              "LỘ TRÌNH PHẢN XẠ NÓI TỰ NHIÊN",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF888888), letterSpacing: 1),
            ),
            const SizedBox(height: 20),

            // 4. BẢN ĐỒ LỘ TRÌNH UỐN LƯỢN HÌNH SIN KÈM VÒNG NHẪN PROGRESS RING
            ..._units.asMap().entries.map((entry) {
              final int index = entry.key;
              final LessonUnit unit = entry.value;
              final double xOffset = math.sin(index * 0.85) * 75.0;

              return Center(
                child: Transform.translate(
                  offset: Offset(xOffset, 0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    child: _build3DUnitNode(unit, index),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _build3DUnitNode(LessonUnit unit, int index) {
    final isUnlocked = unit.isUnlocked;
    final int qualifiedDays = ProgressService.getQualifiedDaysCount(unit.id);
    final bool isCompletedCycle = qualifiedDays >= ProgressService.minRequiredDays;
    final double cycleProgress = unit.calculateProgress(qualifiedDays);

    Color nodeColor = const Color(0xFFE5E5E5);
    Color shadowColor = const Color(0xFFCCCCCC);
    IconData icon = Icons.lock_rounded;

    if (isUnlocked) {
      if (isCompletedCycle) {
        nodeColor = const Color(0xFFFFC800);
        shadowColor = const Color(0xFFCCA000);
        icon = Icons.emoji_events_rounded;
      } else {
        nodeColor = const Color(0xFF58CC02);
        shadowColor = const Color(0xFF46A302);
        icon = Icons.play_arrow_rounded;
      }
    }

    return GestureDetector(
      onTap: () => _showUnitModesBottomSheet(unit, index),
      child: Column(
        children: [
          CustomPaint(
            painter: _DeepLearningRingPainter(
              progress: cycleProgress,
              isCompleted: isCompletedCycle,
              isUnlocked: isUnlocked,
            ),
            child: Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              child: Container(
                width: 76,
                height: 72,
                decoration: BoxDecoration(
                  color: nodeColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      offset: const Offset(0, 6),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      icon,
                      color: isUnlocked ? Colors.white : const Color(0xFFAFAFAF),
                      size: 36,
                    ),
                    if (isUnlocked && !isCompletedCycle && qualifiedDays > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(Icons.star_rounded, color: Colors.orange, size: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E5E5)),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1)),
              ],
            ),
            child: Column(
              children: [
                Text(
                  unit.title.split(':').first,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: isUnlocked ? const Color(0xFF3C3C3C) : const Color(0xFFAFAFAF),
                  ),
                ),
                Text(
                  isUnlocked ? "Ngày $qualifiedDays/7" : "Khóa 🔒",
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isUnlocked
                        ? (isCompletedCycle ? const Color(0xFFCCA000) : const Color(0xFF58CC02))
                        : const Color(0xFFAFAFAF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeepLearningRingPainter extends CustomPainter {
  final double progress;
  final bool isCompleted;
  final bool isUnlocked;

  const _DeepLearningRingPainter({
    required this.progress,
    required this.isCompleted,
    required this.isUnlocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 8) / 2;

    final backgroundPaint = Paint()
      ..color = isUnlocked ? const Color(0xFFE5E7EB) : const Color(0xFFEEEEEE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    if (!isUnlocked || progress <= 0.0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final List<Color> gradientColors = isCompleted
        ? [const Color(0xFFFF9600), const Color(0xFFFFD700), const Color(0xFFFF9600)]
        : [const Color(0xFF1CB0F6), const Color(0xFF58CC02), const Color(0xFF1CB0F6)];

    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: 3 * math.pi / 2,
      colors: gradientColors,
      transform: const GradientRotation(-math.pi / 2),
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, progressPaint);

    if (progress > 0.05 && progress < 0.98 && !isCompleted) {
      final currentAngle = -math.pi / 2 + sweepAngle;
      final headX = center.dx + radius * math.cos(currentAngle);
      final headY = center.dy + radius * math.sin(currentAngle);

      final glowPaint = Paint()
        ..color = const Color(0xFF58CC02)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawCircle(Offset(headX, headY), 3.0, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DeepLearningRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isCompleted != isCompleted ||
        oldDelegate.isUnlocked != isUnlocked;
  }
}