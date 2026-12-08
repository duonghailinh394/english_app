import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/core/services/progress_service.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';
import 'package:english_app/features/lesson/data/unit_01_data.dart';
import 'package:english_app/core/services/audio_lesson_manager.dart';

class InteractiveStoryScreen extends StatefulWidget {
  final LessonUnit unit;

  const InteractiveStoryScreen({
    super.key,
    this.unit = Unit01KissRepository.unit1,
  });

  @override
  State<InteractiveStoryScreen> createState() => _InteractiveStoryScreenState();
}

enum LessonTab { story, vocab, miniStory, pov }

class _InteractiveStoryScreenState extends State<InteractiveStoryScreen>
    with SingleTickerProviderStateMixin {
  final AudioLessonManager _audioManager = AudioLessonManager();

  LessonTab _currentTab = LessonTab.story;
  int _selectedMiniStoryPartIndex = 0;
  bool _isPocketMode = false;
  bool _isAdvancingPart = false;

  Timer? _transitionCountdownTimer;

  int _vocabSubTab = 0;
  List<GlobalKey> _vocabItemKeys = [];

  bool _isVocabCalibratorOpen = false;
  int _calibVocabIndex = 0;
  Duration? _vocabStartTimestamp;
  final List<Map<String, dynamic>> _calibratedVocabEntries = [];

  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  double _currentPlaybackSpeed = 1.0;

  Timer? _deepLearningTicker;
  int _todayTotalSec = 0;
  int _todayMsSec = 0;

  bool _isVocabAutoPlayActive = false;
  bool _isShadowingWaiting = false;
  Timer? _vocabAutoStopTimer;
  Timer? _vocabLoopTransitionTimer;
  late ScrollController _vocabScrollController;

  final Set<String> _bookmarkedCueIds = {};
  String _fullTranscriptContent = "Đang nạp toàn bộ nội dung bài đọc...";
  double _storyFontSize = 16.0;
  final ScrollController _storyScrollController = ScrollController();

  List<VocabItem> get _vocabList =>
      widget.unit.vocabList.isNotEmpty ? widget.unit.vocabList : unit01VocabList;

  int? _focusedVocabIndex;

  static const String _defaultKissTranscript = """A KISS

Carlos buys a new car. It's a very expensive car. It's a huge, blue, fast car. 
While driving down the street, Carlos sees a girl on a bicycle. 
She has long blond hair and is beautiful.

He yells to her, "What's up?"
She ignores him.

He yells, "How's it going?"
She keeps walking and ignores him.

He yells, "Hey, why won't you talk to me? I want to go to dinner with you. I'll take you to an expensive restaurant."

The girl turns, gets off her bike, and looks at him. 
She says, "I don't want to go to dinner. But if you give me your car, I will give you a surprise."

Carlos says, "OK!" 
He jumps out of the car. He gives her the keys and says, "Here are the keys."

The beautiful blond takes the keys and then kisses Carlos on the cheek. 
Then she jumps into the car and drives away.

Carlos stands on the sidewalk. Now he has no car and no girl. 
He says, "That's it, just a kiss on the cheek?"

He gets on her bike and rides home.""";

  late AnimationController _pulseController;
  final FocusNode _keyboardFocusNode = FocusNode();

  MiniStoryTrack? get _currentMiniStoryTrack {
    if (!widget.unit.hasMiniStory) return null;
    if (_selectedMiniStoryPartIndex >= widget.unit.miniStories.length) return null;
    return widget.unit.miniStories[_selectedMiniStoryPartIndex];
  }

  List<ReflexCue> get _activeCuesList {
    return _currentMiniStoryTrack?.cues ?? [];
  }

  bool get _hasContentForCurrentTab {
    switch (_currentTab) {
      case LessonTab.story:
        return widget.unit.storyAudioPath.trim().isNotEmpty;
      case LessonTab.vocab:
        return widget.unit.vocabAudioPath != null &&
            widget.unit.vocabAudioPath!.trim().isNotEmpty;
      case LessonTab.miniStory:
        return widget.unit.hasMiniStory;
      case LessonTab.pov:
        return widget.unit.hasPov;
    }
  }

  @override
  void initState() {
    super.initState();
    ProgressService.init();
    _initDeepLearningTracker();
    _vocabScrollController = ScrollController();
    _vocabItemKeys = List.generate(_vocabList.length, (_) => GlobalKey());
    _loadBookmarkedCues();
    _initAudioEngine();
    _loadFullTranscriptSafe();
    _initPulseAnimation();
  }

  void _initDeepLearningTracker() {
    _todayTotalSec = ProgressService.getTodayTotalSeconds(widget.unit.id);
    _todayMsSec = ProgressService.getTodayMiniStorySeconds(widget.unit.id);

    _deepLearningTicker = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) return;

      if (_isPlaying) {
        final isMiniStory = (_currentTab == LessonTab.miniStory);
        final justQualified = await ProgressService.addActiveStudyTime(
          unitId: widget.unit.id,
          isMiniStory: isMiniStory,
          deltaSeconds: 1,
        );

        if (!mounted) return;
        setState(() {
          _todayTotalSec = ProgressService.getTodayTotalSeconds(widget.unit.id);
          _todayMsSec = ProgressService.getTodayMiniStorySeconds(widget.unit.id);
        });

        if (justQualified && mounted) {
          HapticService.success();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "🎉 XUẤT SẮC! Bạn đã đạt chuẩn học sâu hôm nay (90p tổng + 60p Mini-Story)! +200 XP",
                style: GoogleFonts.nunito(fontWeight: FontWeight.w900),
              ),
              backgroundColor: const Color(0xFF58CC02),
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    });
  }

  Future<void> _loadBookmarkedCues() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList('bookmarked_cues');
      if (savedList != null && mounted) {
        setState(() {
          _bookmarkedCueIds.addAll(savedList);
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải bookmark: $e");
    }
  }

  Future<void> _toggleBookmarkCue(String cueId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_bookmarkedCueIds.contains(cueId)) {
        _bookmarkedCueIds.remove(cueId);
      } else {
        _bookmarkedCueIds.add(cueId);
      }
    });
    await prefs.setStringList('bookmarked_cues', _bookmarkedCueIds.toList());
    HapticService.selection();
  }

  void _initPulseAnimation() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  Future<void> _loadFullTranscriptSafe() async {
    try {
      final byteData = await rootBundle.load(widget.unit.transcriptPath);
      final text = utf8.decode(byteData.buffer.asUint8List(), allowMalformed: true);
      if (mounted) {
        setState(() {
          _fullTranscriptContent =
              text.trim().isNotEmpty ? text.trim() : _defaultKissTranscript;
        });
      }
    } catch (e) {
      debugPrint("⚠️ Kích hoạt bài đọc dự phòng: $e");
      if (mounted) {
        setState(() => _fullTranscriptContent = _defaultKissTranscript);
      }
    }
  }

  void _initAudioEngine() {
    _audioManager.playerStateStream.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state.playing);
      }

      if (state.processingState == ProcessingState.completed &&
          _currentTab == LessonTab.miniStory &&
          !_isAdvancingPart) {
        _trigger15sTransitionPipeline();
      }
    });

    _audioManager.durationStream.listen((d) {
      if (mounted && d != null) {
        setState(() => _totalDuration = d);
      }
    });

    _audioManager.positionStream.listen((position) {
      if (!mounted) return;
      setState(() => _currentPosition = position);

      if (_currentTab == LessonTab.miniStory && !_isAdvancingPart) {
        final cues = _currentMiniStoryTrack?.cues ?? [];
        if (cues.isNotEmpty) {
          final lastCue = cues.last;
          if (position >= lastCue.answerResume + const Duration(seconds: 1)) {
            _trigger15sTransitionPipeline();
          }
        } else if (_totalDuration > Duration.zero &&
            position >= _totalDuration - const Duration(seconds: 2)) {
          _trigger15sTransitionPipeline();
        }
      }

      if (_currentTab == LessonTab.vocab &&
          _vocabSubTab == 1 &&
          !_isVocabAutoPlayActive &&
          !_isVocabCalibratorOpen &&
          _isPlaying) {
        _trackAndScrollVocabByPosition(position);
      }
    });

    if (!kIsWeb) {
      _loadAudioForCurrentTab();
    }
  }

  void _trigger15sTransitionPipeline() {
    if (_isAdvancingPart) return;
    _isAdvancingPart = true;
    _audioManager.pause();

    final totalParts = widget.unit.miniStories.length;
    if (_selectedMiniStoryPartIndex < totalParts - 1) {
      _transitionCountdownTimer?.cancel();
      _transitionCountdownTimer = Timer(const Duration(seconds: 15), () {
        if (mounted && _currentTab == LessonTab.miniStory) {
          _executeAdvancePart();
        }
      });
    } else {
      _handleFinalPartCompleted();
    }
  }

  Future<void> _executeAdvancePart() async {
    setState(() {
      _selectedMiniStoryPartIndex++;
    });
    HapticService.selection();

    await _loadAudioForCurrentTab();
    await _audioManager.play();
    _isAdvancingPart = false;
  }

  Future<void> _handleFinalPartCompleted() async {
    await ProgressService.addXp(100);
    HapticService.success();
    _isAdvancingPart = false;
  }

  Future<void> _loadAudioForCurrentTab({Duration? initialSeek}) async {
    _vocabAutoStopTimer?.cancel();
    _vocabLoopTransitionTimer?.cancel();

    try {
      await _audioManager.pause();
    } catch (_) {}

    String? audioToLoad;

    switch (_currentTab) {
      case LessonTab.story:
        final path = widget.unit.storyAudioPath;
        if (path.trim().isNotEmpty) audioToLoad = path.trim();
        break;
      case LessonTab.vocab:
        final path = widget.unit.vocabAudioPath;
        if (path != null && path.trim().isNotEmpty) audioToLoad = path.trim();
        break;
      case LessonTab.miniStory:
        final path = _currentMiniStoryTrack?.audioPath;
        if (path != null && path.trim().isNotEmpty) audioToLoad = path.trim();
        break;
      case LessonTab.pov:
        if (widget.unit.hasPov) {
          audioToLoad = widget.unit.povAudioPath!.trim();
        }
        break;
    }

    if (audioToLoad == null) {
      try {
        await _audioManager.pause();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _currentPosition = Duration.zero;
          _totalDuration = Duration.zero;
          _isPlaying = false;
        });
      }
      return;
    }

    try {
      await _audioManager.loadAudio(audioToLoad, initialSeek: initialSeek);
    } catch (e) {
      debugPrint("Lỗi nạp audio: $e");
    }
  }

  void _togglePlaybackSpeed() {
    HapticService.selection();
    _audioManager.togglePlaybackSpeed();
    setState(() {
      _currentPlaybackSpeed = _audioManager.currentSpeed;
    });
  }

  void _switchTab(LessonTab newTab) async {
    if (_currentTab == newTab) return;
    HapticService.selection();
    _stopVocabAutoPlay();
    _transitionCountdownTimer?.cancel();

    setState(() {
      _currentTab = newTab;
      _focusedVocabIndex = null;
      _isAdvancingPart = false;
      _isVocabCalibratorOpen = false;
    });

    await _loadAudioForCurrentTab();
  }

  void _switchMiniStoryPart(int index) async {
    if (_selectedMiniStoryPartIndex == index) return;
    HapticService.selection();
    _transitionCountdownTimer?.cancel();

    setState(() {
      _selectedMiniStoryPartIndex = index;
      _isAdvancingPart = false;
    });
    await _loadAudioForCurrentTab();
  }

  void _scrollToVocabIndex(int index) {
    if (!mounted || index < 0 || index >= _vocabList.length) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      bool scrolled = false;

      if (index < _vocabItemKeys.length) {
        final ctx = _vocabItemKeys[index].currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOutCubic,
            alignment: 0.25,
            alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
          );
          scrolled = true;
        }
      }

      if (!scrolled && _vocabScrollController.hasClients) {
        const double headerOffset = 85.0;
        const double cardEstimatedHeight = 185.0;
        final double target = headerOffset + (index * cardEstimatedHeight);
        final double maxScroll = _vocabScrollController.position.maxScrollExtent;

        _vocabScrollController.animateTo(
          target.clamp(0.0, maxScroll),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _trackAndScrollVocabByPosition(Duration position) {
    for (int i = 0; i < _vocabList.length; i++) {
      final currentStart = _vocabList[i].audioTimestamp;
      final nextStart = i < _vocabList.length - 1
          ? _vocabList[i + 1].audioTimestamp
          : (_totalDuration > Duration.zero ? _totalDuration : const Duration(hours: 1));

      if (position >= currentStart && position < nextStart) {
        if (_focusedVocabIndex != i) {
          setState(() {
            _focusedVocabIndex = i;
          });
          _scrollToVocabIndex(i);
        }
        break;
      }
    }
  }

  Duration _getSentenceSliceDuration(VocabItem item, int index) {
    if (item.duration > const Duration(seconds: 2) && item.duration <= const Duration(seconds: 10)) {
      return item.duration;
    }
    if (index + 1 < _vocabList.length) {
      final nextTs = _vocabList[index + 1].audioTimestamp;
      if (nextTs > item.audioTimestamp) {
        final diff = nextTs - item.audioTimestamp;
        if (diff >= const Duration(seconds: 3) && diff <= const Duration(seconds: 8)) {
          return diff;
        }
      }
    }
    return const Duration(seconds: 5);
  }

  void _startVocabAutoPlay() {
    final startIdx = _focusedVocabIndex ?? 0;
    final safeIdx = (startIdx >= 0 && startIdx < _vocabList.length) ? startIdx : 0;
    _playVocabSentenceAtIndex(safeIdx, isAutoPlay: true);
  }

  void _stopVocabAutoPlay() {
    _vocabAutoStopTimer?.cancel();
    _vocabLoopTransitionTimer?.cancel();
    _vocabAutoStopTimer = null;
    _vocabLoopTransitionTimer = null;
    _audioManager.pause();

    if (mounted) {
      setState(() {
        _isVocabAutoPlayActive = false;
        _isShadowingWaiting = false;
      });
    }
  }

  Future<void> _playVocabSentenceAtIndex(int index, {required bool isAutoPlay}) async {
    if (index < 0 || index >= _vocabList.length) return;
    final item = _vocabList[index];

    _vocabAutoStopTimer?.cancel();
    _vocabLoopTransitionTimer?.cancel();

    setState(() {
      _currentTab = LessonTab.vocab;
      _vocabSubTab = 1;
      _focusedVocabIndex = index;
      _isShadowingWaiting = false;
    });

    _scrollToVocabIndex(index);
    HapticService.tapWord();

    final Duration playDuration = _getSentenceSliceDuration(item, index);

    try {
      final vocabPath = widget.unit.vocabAudioPath;
      if (vocabPath != null && vocabPath.trim().isNotEmpty) {
        final cleanPath = vocabPath.trim();
        if (_audioManager.currentPath != cleanPath) {
          await _audioManager.loadAudio(cleanPath, initialSeek: item.audioTimestamp);
        } else {
          await _audioManager.seek(item.audioTimestamp);
        }
        await _audioManager.play();
      }
    } catch (e) {
      debugPrint("❌ [Vocab Audio Error]: $e");
    }

    if (isAutoPlay && _isVocabAutoPlayActive) {
      _vocabAutoStopTimer = Timer(playDuration, () {
        if (!mounted || !_isVocabAutoPlayActive || _currentTab != LessonTab.vocab || _vocabSubTab != 1) return;

        _audioManager.pause();

        setState(() {
          _isShadowingWaiting = true;
        });

        _vocabLoopTransitionTimer = Timer(const Duration(seconds: 2), () {
          if (!mounted || !_isVocabAutoPlayActive || _currentTab != LessonTab.vocab || _vocabSubTab != 1) return;

          final nextIndex = index + 1;
          if (nextIndex < _vocabList.length) {
            _playVocabSentenceAtIndex(nextIndex, isAutoPlay: true);
          } else {
            _stopVocabAutoPlay();
            HapticService.success();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  "🎉 Bạn đã hoàn thành toàn bộ bài luyện Shadowing từ vựng!",
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w900),
                ),
                backgroundColor: const Color(0xFF58CC02),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        });
      });
    }
  }

  void _handleVocabCalibratorTap() {
    if (_calibVocabIndex >= _vocabList.length) return;

    if (_vocabStartTimestamp == null) {
      setState(() {
        _vocabStartTimestamp = _currentPosition;
      });
      HapticService.selection();
    } else {
      final endMs = _currentPosition.inMilliseconds;

      _calibratedVocabEntries.add({
        'audioEnd_ms': endMs,
        'pauseEnd_ms': endMs,
      });

      HapticService.success();

      setState(() {
        _calibVocabIndex++;
        _vocabStartTimestamp = null;
      });

      if (_calibVocabIndex < _vocabList.length) {
        _scrollToVocabIndex(_calibVocabIndex);
      }
    }
  }

  void _undoVocabCalibrator() {
    if (_vocabStartTimestamp != null) {
      setState(() {
        _vocabStartTimestamp = null;
      });
      HapticService.selection();
    } else if (_calibVocabIndex > 0) {
      setState(() {
        _calibVocabIndex--;
        if (_calibratedVocabEntries.isNotEmpty) {
          _calibratedVocabEntries.removeLast();
        }
        _vocabStartTimestamp = null;
      });
      HapticService.selection();
      _scrollToVocabIndex(_calibVocabIndex);
    }
  }

  void _exportVocabCalibrationJson() {
    if (_calibratedVocabEntries.isEmpty) return;

    final jsonStr = const JsonEncoder.withIndent('  ').convert(_calibratedVocabEntries);
    Clipboard.setData(ClipboardData(text: jsonStr));
    HapticService.success();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "✅ Đã sao chép ${_calibratedVocabEntries.length} mốc JSON Từ vựng vào Clipboard!",
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF58CC02),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _openReflexMilestoneVaultModal() {
    HapticService.selection();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final List<ReflexCue> allUnitCues = [];
            if (widget.unit.hasMiniStory) {
              for (var track in widget.unit.miniStories) {
                allUnitCues.addAll(track.cues);
              }
            }
            final bookmarkedCues = allUnitCues.where((c) => _bookmarkedCueIds.contains(c.id)).toList();

            return Container(
              height: MediaQuery.of(modalContext).size.height * 0.75,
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
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.bookmark_rounded, color: Color(0xFFFF9600), size: 24),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "KHO MỐC PHẢN XẠ CẦN ÔN",
                                style: GoogleFonts.nunito(
                                    fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                              ),
                              Text(
                                "${bookmarkedCues.length} câu phản xạ chưa nghe rõ",
                                style: GoogleFonts.nunito(
                                    fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF666666)),
                        onPressed: () => Navigator.pop(modalContext),
                      ),
                    ],
                  ),
                  const Divider(height: 16, color: Color(0xFFE5E5E5)),
                  Expanded(
                    child: bookmarkedCues.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.bookmark_border_rounded, size: 60, color: Color(0xFFCCCCCC)),
                                const SizedBox(height: 10),
                                Text(
                                  "Chưa có mốc phản xạ nào được lưu!",
                                  style: GoogleFonts.nunito(
                                      fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF777777)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Các câu hỏi phản xạ đã lưu sẽ hiển thị ở đây để bạn nghe lại.",
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.nunito(
                                      fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFFAAAAAA)),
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
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            cue.questionText,
                                            style: GoogleFonts.nunito(
                                                fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6)),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: "Đã nghe rõ (Xóa khỏi kho ôn tập)",
                                          icon: const Icon(
                                            Icons.star_rounded,
                                            color: Color(0xFFFFB300),
                                            size: 28,
                                          ),
                                          onPressed: () async {
                                            HapticService.selection();
                                            await _toggleBookmarkCue(cue.id);
                                            if (!modalContext.mounted) return;
                                            setModalState(() {});
                                            setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Đáp án mẫu: ${cue.sampleAnswer}",
                                      style: GoogleFonts.nunito(
                                          fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF4B4B4B)),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(color: Color(0xFFFF9600)),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                        ),
                                        icon: const Icon(Icons.headphones_rounded, size: 18, color: Color(0xFFFF9600)),
                                        label: Text(
                                          "Nghe lại mốc (${_formatDuration(cue.questionEnd)})",
                                          style: GoogleFonts.nunito(
                                              fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFFFF9600)),
                                        ),
                                        onPressed: () {
                                          Navigator.pop(modalContext);
                                          if (_currentTab != LessonTab.miniStory) {
                                            setState(() => _currentTab = LessonTab.miniStory);
                                            _loadAudioForCurrentTab(initialSeek: cue.questionEnd);
                                          } else {
                                            _audioManager.seek(cue.questionEnd).then((_) {
                                              _audioManager.play();
                                            });
                                          }
                                        },
                                      ),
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

  void _openVocabLensModal(VocabItem item) {
    HapticService.tapWord();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final savedVocabIds = ProgressService.getSavedVocabIds();
            final isSaved = savedVocabIds.contains(item.id);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -4))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.word,
                              style: GoogleFonts.nunito(
                                  fontSize: 26, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              item.ipa,
                              style: GoogleFonts.nunito(
                                  fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF1CB0F6)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFFFB74D)),
                            ),
                            child: Text(
                              item.partOfSpeech,
                              style: GoogleFonts.nunito(
                                  fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFFE65100)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: isSaved ? "Đã lưu trong Kho Phản Xạ" : "Lưu vào Kho Phản Xạ",
                            icon: Icon(
                              isSaved ? Icons.star_rounded : Icons.star_border_rounded,
                              color: isSaved ? const Color(0xFFFFB300) : const Color(0xFF9E9E9E),
                              size: 32,
                            ),
                            onPressed: () async {
                              HapticService.selection();
                              final messenger = ScaffoldMessenger.of(modalContext);
                              final nowSaved = await ProgressService.toggleSaveVocab(item.id);

                              if (!modalContext.mounted) return;
                              setModalState(() {});
                              setState(() {});

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    nowSaved
                                        ? "⭐ Đã thêm \"${item.word}\" vào Kho Từ Vựng Phản Xạ!"
                                        : "Đã gỡ khỏi Kho Từ Vựng",
                                    style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor:
                                      nowSaved ? const Color(0xFFFF9600) : const Color(0xFF555555),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F9FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE8ECEF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "ĐỊNH NGHĨA (EFFORTLESS ENGLISH):",
                          style: GoogleFonts.nunito(
                              fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF888888)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.definition,
                          style: GoogleFonts.nunito(
                              fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF333333)),
                        ),
                        const Divider(height: 16, color: Color(0xFFE5E5E5)),
                        Text(
                          "TRONG BÀI ĐỌC:",
                          style: GoogleFonts.nunito(
                              fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF888888)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "\"${item.sentence}\"",
                          style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic,
                              color: const Color(0xFF555555)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF9600),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 2,
                      ),
                      icon: const Icon(Icons.headphones_rounded, size: 22),
                      label: Text(
                        "🎧 Nghe câu này (${_formatDuration(item.audioTimestamp)})",
                        style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                      onPressed: () {
                        Navigator.pop(modalContext);
                        final targetIndex = _vocabList.indexWhere((v) => v.id == item.id);
                        if (targetIndex != -1) {
                          _playVocabSentenceAtIndex(targetIndex, isAutoPlay: _isVocabAutoPlayActive);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openReflexVaultModal() {
    HapticService.selection();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (vaultContext, setVaultState) {
            final savedIds = ProgressService.getSavedVocabIds();
            final savedVocabs =
                _vocabList.where((v) => savedIds.contains(v.id)).toList();

            return Container(
              height: MediaQuery.of(vaultContext).size.height * 0.75,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 20,
                      offset: Offset(0, -4))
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
                          borderRadius: BorderRadius.circular(10)),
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
                        icon: const Icon(Icons.close_rounded,
                            color: Color(0xFF666666)),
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
                                  border:
                                      Border.all(color: const Color(0xFFE5E7EB)),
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
                                            await ProgressService.removeSavedVocab(
                                                item.id);
                                            if (!vaultContext.mounted) return;
                                            setVaultState(() {});
                                            setState(() {});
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
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                              color: Color(0xFFFF9600)),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 8),
                                        ),
                                        icon: const Icon(
                                            Icons.headphones_rounded,
                                            size: 18,
                                            color: Color(0xFFFF9600)),
                                        label: Text(
                                          "Nghe câu này (${_formatDuration(item.audioTimestamp)})",
                                          style: GoogleFonts.nunito(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: const Color(0xFFFF9600)),
                                        ),
                                        onPressed: () {
                                          Navigator.pop(vaultContext);
                                          final targetIndex = _vocabList.indexWhere((v) => v.id == item.id);
                                          if (targetIndex != -1) {
                                            _playVocabSentenceAtIndex(targetIndex, isAutoPlay: _isVocabAutoPlayActive);
                                          }
                                        },
                                      ),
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

  String _formatDurationWithMillis(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final millis = (d.inMilliseconds.remainder(1000) ~/ 100).toString();
    return "$minutes:$seconds.$millis";
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (_isVocabCalibratorOpen) {
        _handleVocabCalibratorTap();
      } else {
        HapticService.tapWord();
        _togglePlayPause();
      }
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.enter && _isVocabCalibratorOpen) {
      _handleVocabCalibratorTap();
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      HapticService.selection();
      _audioManager.seek(_currentPosition - const Duration(seconds: 3));
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      HapticService.selection();
      _audioManager.seek(_currentPosition + const Duration(seconds: 3));
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  Future<void> _togglePlayPause() async {
    if (!_hasContentForCurrentTab) return;

    try {
      if (_currentTab == LessonTab.vocab && _vocabSubTab == 1) {
        if (_isVocabAutoPlayActive) {
          if (_isPlaying) {
            _stopVocabAutoPlay();
          } else {
            final curIndex = _focusedVocabIndex ?? 0;
            _playVocabSentenceAtIndex(curIndex, isAutoPlay: true);
          }
          return;
        }
      }

      await _audioManager.togglePlayPause();
    } catch (e) {
      debugPrint("❌ Lỗi phát audio trong _togglePlayPause: $e");
    }
  }

  @override
  void dispose() {
    _transitionCountdownTimer?.cancel();
    _deepLearningTicker?.cancel();
    _audioManager.pause();
    _vocabAutoStopTimer?.cancel();
    _vocabLoopTransitionTimer?.cancel();
    _storyScrollController.dispose();
    _vocabScrollController.dispose();
    _pulseController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  Widget _buildDeepLearningHudBar() {
    final int qualifiedDays = ProgressService.getQualifiedDaysCount(widget.unit.id);
    final int totalMin = _todayTotalSec ~/ 60;
    final int msMin = _todayMsSec ~/ 60;
    final bool isTotalDone = totalMin >= 90;
    final bool isMsDone = msMin >= 60;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.headphones_rounded,
                size: 16,
                color: isTotalDone ? const Color(0xFF58CC02) : const Color(0xFF1CB0F6),
              ),
              const SizedBox(width: 4),
              Text(
                "Tổng: $totalMin/90p",
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: isTotalDone ? const Color(0xFF58CC02) : const Color(0xFF2B2B2B),
                ),
              ),
            ],
          ),
          Container(width: 1, height: 14, color: const Color(0xFFE0E0E0)),
          Row(
            children: [
              Icon(
                Icons.bolt_rounded,
                size: 16,
                color: isMsDone ? const Color(0xFF58CC02) : const Color(0xFFFF9600),
              ),
              const SizedBox(width: 2),
              Text(
                "MS: $msMin/60p",
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: isMsDone ? const Color(0xFF58CC02) : const Color(0xFF2B2B2B),
                ),
              ),
            ],
          ),
          Container(width: 1, height: 14, color: const Color(0xFFE0E0E0)),
          Row(
            children: [
              const Icon(Icons.calendar_month_rounded, size: 16, color: Color(0xFF9C27B0)),
              const SizedBox(width: 4),
              Text(
                "Đạt: $qualifiedDays/7 ngày",
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: qualifiedDays >= 7 ? const Color(0xFF58CC02) : const Color(0xFF9C27B0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVocabCalibratorBanner() {
    final bool isWaitingForEnd = _vocabStartTimestamp != null;
    final String currentWord = _calibVocabIndex < _vocabList.length
        ? _vocabList[_calibVocabIndex].word
        : "Đã xong toàn bộ từ!";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isWaitingForEnd ? const Color(0xFF58CC02) : const Color(0xFFFF9600),
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isWaitingForEnd ? const Color(0xFF58CC02) : const Color(0xFFFF9600)).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Căn chỉnh: Từ ${_calibVocabIndex + 1}/${_vocabList.length} • \"$currentWord\"",
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: isWaitingForEnd ? const Color(0xFF388E3C) : const Color(0xFFE65100),
                  ),
                ),
              ),
              Text(
                _formatDurationWithMillis(_currentPosition),
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: const Color(0xFFB71C1C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _handleVocabCalibratorTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isWaitingForEnd ? const Color(0xFF58CC02) : const Color(0xFFFF9600),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), offset: Offset(0, 4), blurRadius: 4),
                ],
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isWaitingForEnd ? Icons.check_circle_rounded : Icons.flag_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isWaitingForEnd
                        ? "2. CHỐT KẾT THÚC CÂU \"$currentWord\" [Enter/Space]"
                        : "1. CHỐT BẮT ĐẦU TỪ \"$currentWord\" [Enter/Space]",
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFCCCCCC)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  icon: const Icon(Icons.undo_rounded, size: 16, color: Color(0xFF666666)),
                  label: Text(
                    "Hoàn tác",
                    style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF666666)),
                  ),
                  onPressed: _undoVocabCalibrator,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1CB0F6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  icon: const Icon(Icons.content_copy_rounded, size: 16),
                  label: Text(
                    "Xuất JSON (${_calibratedVocabEntries.length} từ)",
                    style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900),
                  ),
                  onPressed: _exportVocabCalibrationJson,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4B4B4B)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.unit.title,
                style: GoogleFonts.nunito(
                    fontSize: 17, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _getAppBarSubtitle(),
                style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF1CB0F6)),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: _isPocketMode ? "Tắt chế độ Bỏ Túi" : "Bật Pocket Mode (Rảnh tay)",
              icon: Icon(
                _isPocketMode ? Icons.headphones_rounded : Icons.headphones_outlined,
                color: _isPocketMode ? const Color(0xFF58CC02) : const Color(0xFF777777),
                size: 26,
              ),
              onPressed: () {
                HapticService.selection();
                setState(() {
                  _isPocketMode = !_isPocketMode;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isPocketMode
                          ? "🎧 Đã bật Pocket Mode: Màn hình khóa tiết kiệm pin, gõ đùi nhắc nói!"
                          : "Đã trở về giao diện thường.",
                      style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: _isPocketMode ? const Color(0xFF58CC02) : const Color(0xFF555555),
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
            ),

            if (_currentTab == LessonTab.vocab && _vocabSubTab == 1)
              IconButton(
                tooltip: _isVocabCalibratorOpen ? "Tắt Căn Chỉnh Từ Vựng" : "Bật Vocab Smart Calibrator",
                icon: Icon(
                  Icons.tune_rounded,
                  color: _isVocabCalibratorOpen ? const Color(0xFFFF9600) : const Color(0xFF777777),
                  size: 26,
                ),
                onPressed: () {
                  HapticService.selection();
                  setState(() {
                    _isVocabCalibratorOpen = !_isVocabCalibratorOpen;
                    _vocabStartTimestamp = null;
                    if (_isVocabCalibratorOpen) {
                      _stopVocabAutoPlay();
                    }
                  });
                },
              ),

            IconButton(
              tooltip: "Kho mốc phản xạ cần ôn tập",
              icon: const Icon(Icons.bookmark_rounded, color: Color(0xFFFF9600), size: 28),
              onPressed: _openReflexMilestoneVaultModal,
            ),
            IconButton(
              tooltip: "Kho từ vựng phản xạ (Reflex Vault)",
              icon: const Icon(Icons.bookmark_added_rounded, color: Color(0xFFFF9600), size: 26),
              onPressed: _openReflexVaultModal,
            ),
            if (_currentTab == LessonTab.story)
              IconButton(
                tooltip: "Thay đổi cỡ chữ",
                icon: const Icon(Icons.format_size_rounded, color: Color(0xFF555555)),
                onPressed: () {
                  HapticService.selection();
                  setState(() {
                    _storyFontSize = _storyFontSize >= 22.0 ? 15.0 : _storyFontSize + 2.0;
                  });
                },
              ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildDeepLearningHudBar(),
                  _buildAdaptiveCapsuleBar(),
                  if (_isVocabCalibratorOpen && _currentTab == LessonTab.vocab && _vocabSubTab == 1)
                    _buildVocabCalibratorBanner(),
                  if (_currentTab == LessonTab.miniStory && widget.unit.hasMultipleMiniStories)
                    _buildMiniStoryPartSelector(),
                  Expanded(
                    child: _buildBodyForCurrentTab(),
                  ),
                  if (_hasContentForCurrentTab) _buildAudioControlDeck(),
                ],
              ),
              if (_isPocketMode) _buildPocketModeCurtain(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPocketModeCurtain() {
    return Positioned.fill(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final pulse = _pulseController.value;
                return Transform.scale(
                  scale: 1.0 + (0.08 * pulse),
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF333333), width: 2),
                    ),
                    child: const Icon(Icons.headphones_rounded, size: 48, color: Color(0xFF666666)),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              "POCKET REFLEX MODE",
              style: GoogleFonts.nunito(
                fontSize: 16,
                letterSpacing: 2,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF888888),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Màn hình đã khóa chống chạm nhầm.\nCất máy vào túi để luyện nghe ngấm thụ động.",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF555555), height: 1.5),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF444444)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.lock_open_rounded, color: Colors.white, size: 20),
                label: Text(
                  "Chạm đúp để mở lại màn hình thường",
                  style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                ),
                onPressed: () {
                  HapticService.selection();
                  setState(() {
                    _isPocketMode = false;
                  });
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  String _getAppBarSubtitle() {
    switch (_currentTab) {
      case LessonTab.story:
        return "Đọc ngấm & Chạm từ vựng";
      case LessonTab.vocab:
        return _vocabSubTab == 0 ? "Bài giảng từ vựng" : "Luyện câu & Shadowing Loop";
      case LessonTab.miniStory:
        return "Nghe ngấm phản xạ thuần túy (Nghỉ 15s chuyển bài)";
      case LessonTab.pov:
        return "Luyện ngữ pháp tiềm thức";
    }
  }

  Widget _buildBodyForCurrentTab() {
    switch (_currentTab) {
      case LessonTab.story:
        return _buildInteractiveStoryReader();
      case LessonTab.vocab:
        if (widget.unit.vocabAudioPath == null || widget.unit.vocabAudioPath!.trim().isEmpty) {
          return _buildEmptyStateTab(
            title: "Chưa có bài Vocab",
            description: "Bài học này chưa có file giảng từ vựng riêng biệt.",
            icon: Icons.lightbulb_outline_rounded,
          );
        }
        return _buildInteractiveVocabStudio();
      case LessonTab.miniStory:
        return _buildMiniStoryStudio();
      case LessonTab.pov:
        if (!widget.unit.hasPov) {
          return _buildEmptyStateTab(
            title: "Chưa có bài POV",
            description: "Unit này tập trung xây dựng phản xạ ngữ pháp tự nhiên qua các bài Mini-Story.\n\nBài học Point of View sẽ xuất hiện ở các Unit nâng cao tiếp theo!",
            icon: Icons.hourglass_disabled_rounded,
          );
        }
        return _buildDedicatedPovStudio();
    }
  }

  Widget _buildEmptyStateTab({
    required String title,
    required String description,
    required IconData icon,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: Color(0xFFF0F2F5), shape: BoxShape.circle),
              child: Icon(icon, size: 64, color: const Color(0xFF9E9E9E)),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 14, height: 1.6, fontWeight: FontWeight.w600, color: const Color(0xFF777777)),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1CB0F6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                elevation: 0,
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              label: Text(
                "Trở về bài đọc Story",
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              onPressed: () => _switchTab(LessonTab.story),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdaptiveCapsuleBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFF0F2F5), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            _buildCapsuleItem("🎧 Story", LessonTab.story),
            _buildCapsuleItem("💡 Vocab", LessonTab.vocab),
            _buildCapsuleItem("⚡ Mini-Story", LessonTab.miniStory),
            _buildCapsuleItem("⏳ POV", LessonTab.pov),
          ],
        ),
      ),
    );
  }

  Widget _buildCapsuleItem(String label, LessonTab tab) {
    final isSelected = _currentTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchTab(tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected ? const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))] : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
              color: isSelected ? const Color(0xFF1CB0F6) : const Color(0xFF777777),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStoryPartSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      color: Colors.white,
      child: Row(
        children: List.generate(widget.unit.miniStories.length, (idx) {
          final part = widget.unit.miniStories[idx];
          final isSelected = _selectedMiniStoryPartIndex == idx;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(
                part.title,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: isSelected ? Colors.white : const Color(0xFF555555),
                ),
              ),
              selected: isSelected,
              selectedColor: const Color(0xFF58CC02),
              backgroundColor: const Color(0xFFF0F2F5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (_) => _switchMiniStoryPart(idx),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildInteractiveStoryReader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFFE5F6FD), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.touch_app_rounded, color: Color(0xFF1CB0F6), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "TOÀN VĂN BÀI ĐỌC TƯƠNG TÁC",
                            style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF777777), letterSpacing: 0.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            "Chạm vào từ màu xanh để tra & gắn sao ⭐",
                            style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF1CB0F6)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: "Sao chép bài đọc",
                icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF888888)),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _fullTranscriptContent));
                  HapticService.selection();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Đã sao chép bài đọc vào Clipboard!", style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFF1CB0F6),
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFF0F0F0)),
          Expanded(
            child: Scrollbar(
              controller: _storyScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _storyScrollController,
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Text.rich(
                    TextSpan(
                      children: _buildHighlightedTextSpans(_fullTranscriptContent),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<InlineSpan> _buildHighlightedTextSpans(String content) {
    final List<InlineSpan> spans = [];
    final lowerContent = content.toLowerCase();

    final sortedVocab = List<VocabItem>.from(_vocabList)
      ..sort((a, b) => b.word.length.compareTo(a.word.length));

    final List<Map<String, dynamic>> occurrences = [];
    for (var vocab in sortedVocab) {
      final target = vocab.word.toLowerCase();
      int startIndex = 0;
      while (true) {
        final found = lowerContent.indexOf(target, startIndex);
        if (found == -1) break;

        final overlaps = occurrences.any((occ) =>
            (found >= occ['start'] && found < occ['end']) ||
            (found + target.length > occ['start'] && found + target.length <= occ['end']));

        if (!overlaps) {
          occurrences.add({
            'start': found,
            'end': found + target.length,
            'vocab': vocab,
          });
        }
        startIndex = found + target.length;
      }
    }

    occurrences.sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));

    int currentIndex = 0;
    for (var occ in occurrences) {
      final start = occ['start'] as int;
      final end = occ['end'] as int;
      final VocabItem vocab = occ['vocab'] as VocabItem;

      if (start > currentIndex) {
        spans.add(
          TextSpan(
            text: content.substring(currentIndex, start),
            style: GoogleFonts.nunito(
              fontSize: _storyFontSize,
              height: 1.85,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2C3E50),
            ),
          ),
        );
      }

      final matchedText = content.substring(start, end);
      spans.add(
        TextSpan(
          text: matchedText,
          style: GoogleFonts.nunito(
            fontSize: _storyFontSize,
            height: 1.85,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF0C7BB5),
            backgroundColor: const Color(0xFFE1F5FE),
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
            decorationColor: const Color(0xFF1CB0F6),
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _openVocabLensModal(vocab),
        ),
      );

      currentIndex = end;
    }

    if (currentIndex < content.length) {
      spans.add(
        TextSpan(
          text: content.substring(currentIndex),
          style: GoogleFonts.nunito(
            fontSize: _storyFontSize,
            height: 1.85,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF2C3E50),
          ),
        ),
      );
    }

    return spans;
  }

  Widget _buildInteractiveVocabStudio() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticService.selection();
                    _stopVocabAutoPlay();
                    setState(() {
                      _vocabSubTab = 0;
                      _isVocabCalibratorOpen = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _vocabSubTab == 0 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _vocabSubTab == 0 ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))] : [],
                    ),
                    child: Text(
                      "🎧 Nghe Toàn Bài",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: _vocabSubTab == 0 ? const Color(0xFFFF9600) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticService.selection();
                    _audioManager.pause();
                    setState(() {
                      _vocabSubTab = 1;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _vocabSubTab == 1 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _vocabSubTab == 1 ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))] : [],
                    ),
                    child: Text(
                      "📖 Câu & Shadowing",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: _vocabSubTab == 1 ? const Color(0xFF58CC02) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: _vocabSubTab == 0 ? _buildVocabFullAudioView() : _buildVocabSentencePracticeView(),
        ),
      ],
    );
  }

  Widget _buildVocabFullAudioView() {
    final String pathVal = widget.unit.vocabAudioPath ?? "NULL";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.unit.vocabAudioPath != null ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.unit.vocabAudioPath != null ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "🛠️ [THÔNG TIN BÀI GIẢNG TỪ VỰNG]",
                  style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  "Đường dẫn: $pathVal",
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: widget.unit.vocabAudioPath != null ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: () {
                HapticService.tapWord();
                _togglePlayPause();
              },
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulse = _pulseController.value;
                  return Transform.scale(
                    scale: 1.0 + (0.08 * pulse),
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFFF9600), width: 3.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9600).withValues(alpha: _isPlaying ? 0.35 * pulse : 0.1),
                            blurRadius: _isPlaying ? 22 * pulse + 8 : 10,
                            spreadRadius: _isPlaying ? 8 * pulse : 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _isPlaying ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                          size: 52,
                          color: const Color(0xFFFF9600),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Vocabulary Lecture Studio",
            style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
          ),
          const SizedBox(height: 6),
          Text(
            _isPlaying ? "Đang phát bài giảng từ vựng..." : "Nhấn nút để nghe toàn bộ bài giảng một cách liền mạch",
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFFFF9600)),
          ),
        ],
      ),
    );
  }

  Widget _buildVocabSentencePracticeView() {
    int activeVocabIndex = -1;

    if (_focusedVocabIndex != null && _focusedVocabIndex! >= 0 && _focusedVocabIndex! < _vocabList.length) {
      activeVocabIndex = _focusedVocabIndex!;
    } else {
      for (int i = 0; i < _vocabList.length; i++) {
        final currentStart = _vocabList[i].audioTimestamp;
        final nextStart = i < _vocabList.length - 1
            ? _vocabList[i + 1].audioTimestamp
            : (_totalDuration > Duration.zero ? _totalDuration : const Duration(hours: 1));

        if (_currentPosition >= currentStart && _currentPosition < nextStart) {
          activeVocabIndex = i;
          break;
        }
      }
    }

    if (_vocabItemKeys.length != _vocabList.length) {
      _vocabItemKeys = List.generate(_vocabList.length, (index) => GlobalKey());
    }

    return SingleChildScrollView(
      controller: _vocabScrollController,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            child: SwitchListTile(
              value: _isVocabAutoPlayActive,
              onChanged: (bool value) {
                HapticService.selection();
                setState(() {
                  _isVocabAutoPlayActive = value;
                  _isShadowingWaiting = false;
                  if (value) _isVocabCalibratorOpen = false;
                });

                if (value && _vocabList.isNotEmpty) {
                  _startVocabAutoPlay();
                } else {
                  _stopVocabAutoPlay();
                }
              },
              title: Text(
                "Chế độ Auto-Play (Shadowing Loop)",
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B)),
              ),
              subtitle: Text(
                _isVocabAutoPlayActive
                    ? (_isShadowingWaiting ? "🎤 Đến lượt bạn nhại lại câu (nghỉ 2s)..." : "Đang phát câu - Sẽ dừng 2s để bạn nhại lại")
                    : "Bật để tự động phát từng câu & tự động cuộn",
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _isVocabAutoPlayActive
                      ? (_isShadowingWaiting ? const Color(0xFFFF9600) : const Color(0xFF58CC02))
                      : const Color(0xFF888888),
                ),
              ),
              activeThumbColor: const Color(0xFF58CC02),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            ),
          ),
          ...List.generate(_vocabList.length, (vocabIndex) {
            final item = _vocabList[vocabIndex];
            final bool isActive = vocabIndex == activeVocabIndex;
            final bool isCalibTarget = _isVocabCalibratorOpen && vocabIndex == _calibVocabIndex;

            return Padding(
              key: _vocabItemKeys[vocabIndex],
              padding: const EdgeInsets.only(bottom: 12.0),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  _playVocabSentenceAtIndex(vocabIndex, isAutoPlay: _isVocabAutoPlayActive);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isCalibTarget
                        ? const Color(0xFFE8F5E9)
                        : (isActive ? const Color(0xFFFFF8E1) : Colors.white),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isCalibTarget
                          ? const Color(0xFF58CC02)
                          : (isActive ? const Color(0xFFFF9600) : const Color(0xFFEFEFEF)),
                      width: (isCalibTarget || isActive) ? 2.5 : 1.2,
                    ),
                    boxShadow: isActive
                        ? const [BoxShadow(color: Color(0x33FF9600), blurRadius: 10, offset: Offset(0, 3))]
                        : const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  isActive
                                      ? (_isShadowingWaiting ? Icons.record_voice_over_rounded : Icons.volume_up_rounded)
                                      : Icons.play_circle_outline_rounded,
                                  color: isActive
                                      ? (_isShadowingWaiting ? const Color(0xFF58CC02) : const Color(0xFFFF9600))
                                      : const Color(0xFFAAAAAA),
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.word,
                                  style: GoogleFonts.nunito(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: isActive ? const Color(0xFFE65100) : const Color(0xFF2B2B2B)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.ipa,
                                    style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF888888)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: (isActive ? const Color(0xFFFF9600) : const Color(0xFFEEEEEE)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _formatDuration(item.audioTimestamp),
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: isActive ? Colors.white : const Color(0xFF666666),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          item.partOfSpeech,
                          style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w900, color: const Color(0xFFD97706)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.sentence,
                        style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B), height: 1.35),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "💡 ${item.definition}",
                        style: GoogleFonts.nunito(fontSize: 13, height: 1.4, fontWeight: FontWeight.w700, color: const Color(0xFF4B4B4B)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMiniStoryStudio() {
    final trackTitle = _currentMiniStoryTrack?.title ?? "Mini-Story";
    final totalParts = widget.unit.miniStories.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF58CC02).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                "REFLEX MINI-STORY • PHẦN ${_selectedMiniStoryPartIndex + 1}/$totalParts",
                style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF58CC02),
                    letterSpacing: 1),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                HapticService.tapWord();
                _togglePlayPause();
              },
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulse = _pulseController.value;
                  return Transform.scale(
                    scale: 1.0 + (0.08 * pulse),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFF58CC02), width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF58CC02).withValues(alpha: _isPlaying ? 0.35 * pulse : 0.1),
                            blurRadius: _isPlaying ? 25 * pulse + 8 : 10,
                            spreadRadius: _isPlaying ? 10 * pulse : 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _isPlaying ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                          size: 56,
                          color: const Color(0xFF58CC02),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Text(
              trackTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
            ),
            const SizedBox(height: 4),
            Text(
              _isPlaying ? "Đang phát (Tự động chuyển bài tiếp theo)..." : "Chạm để bắt đầu nghe phản xạ",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF58CC02)),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEBEBEB), width: 1.5),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_rounded, color: Color(0xFF58CC02), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        "CHỈ DẪN LUYỆN TẬP EFFORTLESS:",
                        style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF444444)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Thầy A.J. sẽ liên tục đặt câu hỏi ngắn và tự trả lời ngay sau đó.\n\n"
                    "• Khi câu hỏi cuối cùng kết thúc, ứng dụng sẽ **âm thầm nghỉ 15 giây** để não bộ thẩm thấu, sau đó tự động phát phần tiếp theo (A ➔ B ➔ C).\n"
                    "• Hãy thả lỏng cơ thể, lắng nghe lặp đi lặp lại để tiềm thức tự hấp thụ cấu trúc câu!",
                    style: GoogleFonts.nunito(fontSize: 14, height: 1.6, fontWeight: FontWeight.w600, color: const Color(0xFF555555)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDedicatedPovStudio() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF9600).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                "POV GRAMMAR",
                style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFFFF9600), letterSpacing: 1),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                HapticService.tapWord();
                _togglePlayPause();
              },
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulse = _pulseController.value;
                  return Transform.scale(
                    scale: 1.0 + (0.08 * pulse),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFFF9600), width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9600).withValues(alpha: _isPlaying ? 0.35 * pulse : 0.1),
                            blurRadius: _isPlaying ? 25 * pulse + 8 : 10,
                            spreadRadius: _isPlaying ? 10 * pulse : 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _isPlaying ? Icons.graphic_eq_rounded : Icons.hourglass_bottom_rounded,
                          size: 50,
                          color: const Color(0xFFFF9600),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Text(
              "Point of View Story",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF2B2B2B)),
            ),
            Text(
              "Thì Thời Gian Tiềm Thức",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFFFF9600)),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEBEBEB), width: 1.5),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_rounded, color: Color(0xFFFF9600), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        "CHỈ DẪN SƯ PHẠM:",
                        style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF444444)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Lắng nghe thầy A.J. kể lại cùng một câu chuyện ở các thì khác nhau (quá khứ, hoàn thành, tương lai).\n\nTuyệt đối không phân tích cấu trúc ngữ pháp hay nhớ quy tắc. Hãy lắng nghe nhiều lần để đôi tai tự nhận diện âm thanh của thì thời gian!",
                    style: GoogleFonts.nunito(fontSize: 14, height: 1.6, fontWeight: FontWeight.w600, color: const Color(0xFF555555)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioControlDeck() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -3))],
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveWaveformDeck(
            currentPosition: _currentPosition,
            totalDuration: _totalDuration,
            cues: _activeCuesList,
            passedCueIds: const {},
            onSeek: (newPosition) {
              HapticService.selection();
              if (_currentTab == LessonTab.vocab) {
                _stopVocabAutoPlay();
              }
              _audioManager.seek(newPosition);
            },
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_formatDurationWithMillis(_currentPosition),
                    style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF888888))),
                Text(_formatDuration(_totalDuration),
                    style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF888888))),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _togglePlaybackSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F2F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Text(
                    "${_currentPlaybackSpeed}x",
                    style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w900, color: const Color(0xFF1CB0F6)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: "Lùi 3 giây (←)",
                icon: const Icon(Icons.replay_5_rounded, size: 26, color: Color(0xFF555555)),
                onPressed: () {
                  HapticService.selection();
                  _audioManager.seek(_currentPosition - const Duration(seconds: 3));
                },
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticService.tapWord();
                  _togglePlayPause();
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1CB0F6),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x551CB0F6), blurRadius: 10, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: "Tiến 3 giây (→)",
                icon: const Icon(Icons.forward_5_rounded, size: 26, color: Color(0xFF555555)),
                onPressed: () {
                  HapticService.selection();
                  _audioManager.seek(_currentPosition + const Duration(seconds: 3));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LiveWaveformDeck extends StatelessWidget {
  final Duration currentPosition;
  final Duration totalDuration;
  final List<ReflexCue> cues;
  final Set<String> passedCueIds;
  final Function(Duration) onSeek;

  const LiveWaveformDeck({
    super.key,
    required this.currentPosition,
    required this.totalDuration,
    required this.cues,
    required this.passedCueIds,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = totalDuration.inMilliseconds > 0
        ? (currentPosition.inMilliseconds / totalDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        const double height = 48.0;

        return GestureDetector(
          onTapDown: (details) {
            final double tapRatio = (details.localPosition.dx / width).clamp(0.0, 1.0);
            final int targetMillis = (totalDuration.inMilliseconds * tapRatio).toInt();
            onSeek(Duration(milliseconds: targetMillis));
          },
          child: Container(
            height: height,
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CustomPaint(
              painter: _WaveformPainter(
                progress: progress,
                cues: cues,
                passedCueIds: passedCueIds,
                totalDurationMs: totalDuration.inMilliseconds > 0 ? totalDuration.inMilliseconds : 1,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final List<ReflexCue> cues;
  final Set<String> passedCueIds;
  final int totalDurationMs;

  _WaveformPainter({
    required this.progress,
    required this.cues,
    required this.passedCueIds,
    required this.totalDurationMs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint playedPaint = Paint()
      ..color = const Color(0xFF1CB0F6)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final Paint unplayedPaint = Paint()
      ..color = const Color(0xFFE5E5E5)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    const int barCount = 42;
    final double spacing = size.width / barCount;

    for (int i = 0; i < barCount; i++) {
      final datax = i * spacing + 3;
      final double x = datax.toDouble();
      final double barProgress = i / barCount;

      final double normalizedHeight = (0.3 + 0.7 * ((i % 7) * 0.12 + (i % 3) * 0.05)).clamp(0.2, 1.0);
      final double barHeight = size.height * 0.6 * normalizedHeight;

      final double top = (size.height - barHeight) / 2;
      final double bottom = top + barHeight;

      final Paint paintToUse = barProgress <= progress ? playedPaint : unplayedPaint;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), paintToUse);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}