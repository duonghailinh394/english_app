import 'package:shared_preferences/shared_preferences.dart';

class ProgressService {
  static SharedPreferences? _prefs;
  static bool _isInitialized = false;

  // ==========================================
  // ⭐ HẰNG SỐ MỤC TIÊU HỌC SÂU (7 NGÀY: 90P TỔNG - 60P MINI-STORY)
  // ==========================================
  static const int targetDailyTotalSeconds = 90 * 60;     // 5,400 giây (90 phút tổng)
  static const int targetDailyMiniStorySeconds = 60 * 60; // 3,600 giây (60 phút Mini-Story)
  static const int minRequiredDays = 7;                   // Tối thiểu 7 ngày đạt chuẩn

  /// Khởi tạo SharedPreferences toàn cục
  static Future<void> init() async {
    if (!_isInitialized || _prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _isInitialized = true;
      } catch (e) {
        _isInitialized = false;
      }
    }
  }

  static Future<SharedPreferences> _getInstance() async {
    if (_prefs == null || !_isInitialized) {
      _prefs = await SharedPreferences.getInstance();
      _isInitialized = true;
    }
    return _prefs!;
  }

  // ==========================================
  // QUẢN LÝ XP (ĐIỂM KINH NGHIỆM PHẢN XẠ)
  // ==========================================
  static int getXp() {
    if (_prefs == null) return 0;
    return _prefs!.getInt('user_xp') ?? 0;
  }

  static Future<void> addXp(int amount) async {
    final prefs = await _getInstance();
    final currentXp = prefs.getInt('user_xp') ?? 0;
    await prefs.setInt('user_xp', currentXp + amount);
  }

  // ==========================================
  // ⭐ QUẢN LÝ STREAK ĐỒNG BỘ TUYỆT ĐỐI (SINGLE SOURCE OF TRUTH)
  // ==========================================
  static int getStreak() {
    if (_prefs == null) return 1;
    final int rawStreak = _prefs!.getInt('user_streak') ?? 1;
    
    // Tự động đối soát với số ngày đạt chuẩn thực tế của các Unit
    final int u1Days = getQualifiedDaysCount('unit_01');
    final int u2Days = getQualifiedDaysCount('unit_02_bubbas_food');
    final int maxDays = u1Days > u2Days ? u1Days : u2Days;

    final int effectiveStreak = rawStreak > maxDays ? rawStreak : (maxDays > 0 ? maxDays : 1);

    // Tự động lưu giá trị mới vào SharedPreferences để đồng bộ vĩnh viễn
    if (effectiveStreak > rawStreak) {
      _prefs!.setInt('user_streak', effectiveStreak);
    }

    return effectiveStreak;
  }

  static Future<void> setStreak(int streak) async {
    final prefs = await _getInstance();
    await prefs.setInt('user_streak', streak);
  }

  /// Thuật toán đánh giá và tự động tăng chuỗi Streak theo ngày lịch thực tế
  static Future<void> _evaluateAndUpdateStreak() async {
    final prefs = await _getInstance();
    final now = DateTime.now();
    final todayDateOnly = DateTime(now.year, now.month, now.day);

    final String? lastDateStr = prefs.getString('last_streak_qualified_date');
    int currentStreak = getStreak();

    if (lastDateStr == null) {
      await prefs.setString('last_streak_qualified_date', todayDateOnly.toIso8601String());
      await prefs.setInt('user_streak', currentStreak < 1 ? 1 : currentStreak);
      return;
    }

    final DateTime? lastDate = DateTime.tryParse(lastDateStr);
    if (lastDate == null) {
      await prefs.setString('last_streak_qualified_date', todayDateOnly.toIso8601String());
      return;
    }

    final lastDateOnly = DateTime(lastDate.year, lastDate.month, lastDate.day);
    final differenceInDays = todayDateOnly.difference(lastDateOnly).inDays;

    if (differenceInDays == 0) {
      return;
    } else if (differenceInDays == 1) {
      currentStreak++;
      await prefs.setInt('user_streak', currentStreak);
      await prefs.setString('last_streak_qualified_date', todayDateOnly.toIso8601String());
      await prefs.setBool('streak_pending_rescue', false);
    } else {
      await prefs.setBool('streak_pending_rescue', true);
      await prefs.setString('last_streak_qualified_date', todayDateOnly.toIso8601String());
    }
  }

  static bool isStreakPendingRescue() {
    if (_prefs == null) return false;
    return _prefs!.getBool('streak_pending_rescue') ?? false;
  }

  static Future<void> setStreakPendingRescue(bool isPending) async {
    final prefs = await _getInstance();
    await prefs.setBool('streak_pending_rescue', isPending);
  }

  static bool restoreStreakWithXp() {
    if (_prefs == null) return false;
    final currentXp = getXp();
    if (currentXp >= 500) {
      _prefs!.setInt('user_xp', currentXp - 500);
      _prefs!.setBool('streak_pending_rescue', false);
      return true;
    }
    return false;
  }

  // ==========================================
  // QUẢN LÝ TRÁI TIM SINH MẠNG
  // ==========================================
  static int getHearts() {
    if (_prefs == null) return 5;
    return _prefs!.getInt('user_hearts') ?? 5;
  }

  static Future<void> setHearts(int hearts) async {
    final prefs = await _getInstance();
    await prefs.setInt('user_hearts', hearts.clamp(0, 5));
  }

  static Future<void> refillHearts() async {
    final prefs = await _getInstance();
    await prefs.setInt('user_hearts', 5);
  }

  static int getMinutesToNextHeart() => 25;

  // ==========================================
  // QUẢN LÝ TIẾN TRÌNH HỌC SÂU (DEEP LEARNING ENGINE)
  // ==========================================
  static String get _todayKey {
    final now = DateTime.now();
    return "${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}";
  }

  static Future<bool> addActiveStudyTime({
    required String unitId,
    required bool isMiniStory,
    required int deltaSeconds,
  }) async {
    final prefs = await _getInstance();
    final today = _todayKey;
    final totalKey = 'study_total_${today}_$unitId';
    final msKey = 'study_ms_${today}_$unitId';

    int currentTotal = prefs.getInt(totalKey) ?? 0;
    int currentMs = prefs.getInt(msKey) ?? 0;

    currentTotal += deltaSeconds;
    if (isMiniStory) {
      currentMs += deltaSeconds;
    }

    await prefs.setInt(totalKey, currentTotal);
    await prefs.setInt(msKey, currentMs);

    final qualifiedList = prefs.getStringList('qualified_days_$unitId') ?? [];
    final bool alreadyQualified = qualifiedList.contains(today);

    // KHI ĐẠT ĐỦ ĐỊNH MỨC 90P TỔNG + 60P MINI-STORY TRONG NGÀY
    if (!alreadyQualified &&
        currentTotal >= targetDailyTotalSeconds &&
        currentMs >= targetDailyMiniStorySeconds) {
      qualifiedList.add(today);
      await prefs.setStringList('qualified_days_$unitId', qualifiedList);
      await addXp(200);
      await _evaluateAndUpdateStreak();
      return true;
    }
    return false;
  }

  static int getTodayTotalSeconds(String unitId) {
    if (_prefs == null) return 0;
    return _prefs!.getInt('study_total_${_todayKey}_$unitId') ?? 0;
  }

  static int getTodayMiniStorySeconds(String unitId) {
    if (_prefs == null) return 0;
    return _prefs!.getInt('study_ms_${_todayKey}_$unitId') ?? 0;
  }

  static List<String> getQualifiedDays(String unitId) {
    if (_prefs == null) return [];
    return _prefs!.getStringList('qualified_days_$unitId') ?? [];
  }

  static int getQualifiedDaysCount(String unitId) {
    return getQualifiedDays(unitId).length;
  }

  static bool isTodayQualified(String unitId) {
    return getQualifiedDays(unitId).contains(_todayKey);
  }

  // ==========================================
  // QUẢN LÝ MỞ KHÓA CỨNG UNIT
  // ==========================================
  static bool isUnitUnlocked(String unitId, {String? previousUnitId}) {
    if (_prefs == null) return unitId == 'unit_01' || unitId == 'unit_01_kiss';
    if (unitId == 'unit_01' || unitId == 'unit_01_kiss') return true;

    if (previousUnitId != null && previousUnitId.isNotEmpty) {
      return getQualifiedDaysCount(previousUnitId) >= minRequiredDays;
    }

    if (unitId == 'unit_02' || unitId == 'unit_02_bubbas_food') {
      final u1Days = getQualifiedDaysCount('unit_01') > 0
          ? getQualifiedDaysCount('unit_01')
          : getQualifiedDaysCount('unit_01_kiss');
      return u1Days >= minRequiredDays;
    }

    return _prefs!.getBool('unlocked_$unitId') ?? false;
  }

  static Future<void> unlockUnit(String unitId) async {
    final prefs = await _getInstance();
    await prefs.setBool('unlocked_$unitId', true);
  }

  static bool isUnitCompleted(String unitId) {
    if (_prefs == null) return false;
    return (getQualifiedDaysCount(unitId) >= minRequiredDays) ||
        (_prefs!.getBool('completed_$unitId') ?? false);
  }

  static Future<void> completeUnit({
    String? currentUnitId,
    String? unitId,
    String? nextUnitId,
    int? xpReward,
  }) async {
    final prefs = await _getInstance();
    final String targetUnit = currentUnitId ?? unitId ?? 'unit_01';

    await prefs.setBool('completed_$targetUnit', true);

    final String unlockTarget = nextUnitId ?? (targetUnit == 'unit_01' ? 'unit_02' : '');
    if (unlockTarget.isNotEmpty) {
      await prefs.setBool('unlocked_$unlockTarget', true);
    }

    if (xpReward != null && xpReward > 0) {
      final currentXp = prefs.getInt('user_xp') ?? 0;
      await prefs.setInt('user_xp', currentXp + xpReward);
    }
  }

  // ==========================================
  // THỬ THÁCH HẰNG NGÀY
  // ==========================================
  static bool isDailyChallengeCompleted() {
    if (_prefs == null) return false;
    final lastDateStr = _prefs!.getString('last_daily_challenge_date');
    if (lastDateStr == null) return false;

    final lastDate = DateTime.tryParse(lastDateStr);
    if (lastDate == null) return false;

    final now = DateTime.now();
    return lastDate.year == now.year &&
        lastDate.month == now.month &&
        lastDate.day == now.day;
  }

  static Future<void> completeDailyChallenge() async {
    final prefs = await _getInstance();
    final now = DateTime.now().toIso8601String();
    await prefs.setString('last_daily_challenge_date', now);
    await _evaluateAndUpdateStreak();
  }

  static Future<void> markDailyChallengeCompleted() async => completeDailyChallenge();

  // ==========================================
  // KHO TỪ VỰNG PHẢN XẠ (VAULT)
  // ==========================================
  static List<String> getSavedVocabIds() {
    if (_prefs == null) return [];
    return _prefs!.getStringList('saved_vocab_ids') ?? [];
  }

  static Future<void> saveVocabId(String vocabId) async {
    final prefs = await _getInstance();
    final list = prefs.getStringList('saved_vocab_ids') ?? [];
    if (!list.contains(vocabId)) {
      list.add(vocabId);
      await prefs.setStringList('saved_vocab_ids', list);
    }
  }

  static bool isVocabSaved(String vocabId) {
    if (_prefs == null) return false;
    final list = _prefs!.getStringList('saved_vocab_ids') ?? [];
    return list.contains(vocabId);
  }

  static Future<bool> toggleSaveVocab(String vocabId) async {
    final prefs = await _getInstance();
    final list = prefs.getStringList('saved_vocab_ids') ?? [];
    bool isSaved = false;
    if (list.contains(vocabId)) {
      list.remove(vocabId);
      isSaved = false;
    } else {
      list.add(vocabId);
      isSaved = true;
    }
    await prefs.setStringList('saved_vocab_ids', list);
    return isSaved;
  }

  static Future<void> removeSavedVocab(String vocabId) async {
    final prefs = await _getInstance();
    final list = prefs.getStringList('saved_vocab_ids') ?? [];
    if (list.contains(vocabId)) {
      list.remove(vocabId);
      await prefs.setStringList('saved_vocab_ids', list);
    }
  }

  static Future<void> resetAllProgress() async {
    final prefs = await _getInstance();
    await prefs.clear();
  }
}