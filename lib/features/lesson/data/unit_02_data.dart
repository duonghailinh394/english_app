import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';

class Unit02BubbaRepository {
  // ⭐ 1. DANH SÁCH TỪ VỰNG GỐC CỦA UNIT 2 (BẢO TOÀN CONST)
  static const List<VocabItem> _rawUnit02VocabList = [
    VocabItem(
      id: 'u2_w1',
      word: 'huge',
      ipa: '/hjuːdʒ/',
      partOfSpeech: 'ADJECTIVE',
      definition: 'Extremely large; enormous.',
      sentence: 'Bubba is a huge cat. He weighs 250 pounds!',
      audioTimestamp: Duration(seconds: 45),
      duration: Duration(seconds: 5),
    ),
    VocabItem(
      id: 'u2_w2',
      word: 'weigh',
      ipa: '/weɪ/',
      partOfSpeech: 'VERB',
      definition: 'To have a specified weight.',
      sentence: 'He weighs 250 pounds (113 kg)!',
      audioTimestamp: Duration(minutes: 1, seconds: 15),
      duration: Duration(seconds: 5),
    ),
    VocabItem(
      id: 'u2_w3',
      word: 'neutered',
      ipa: '/ˈnjuː.təd/',
      partOfSpeech: 'ADJECTIVE / VERB',
      definition: 'Castrated or spayed; unable to reproduce.',
      sentence: 'Bubba is huge, and he is neutered.',
      audioTimestamp: Duration(minutes: 1, seconds: 50),
      duration: Duration(seconds: 6),
    ),
    VocabItem(
      id: 'u2_w4',
      word: 'pet store',
      ipa: '/pet stɔːr/',
      partOfSpeech: 'NOUN',
      definition: 'A retail store that sells animals and pet care supplies.',
      sentence: 'Sarah walked to the pet store to buy food.',
      audioTimestamp: Duration(minutes: 2, seconds: 30),
      duration: Duration(seconds: 5),
    ),
    VocabItem(
      id: 'u2_w5',
      word: 'regular price',
      ipa: '/ˈreɡ.jə.lər praɪs/',
      partOfSpeech: 'NOUN PHRASE',
      definition: 'The normal, standard price without any discount.',
      sentence: 'The regular price was \$20 per bag, but she got a deal.',
      audioTimestamp: Duration(minutes: 3, seconds: 10),
      duration: Duration(seconds: 6),
    ),
    VocabItem(
      id: 'u2_w6',
      word: 'a bargain / a deal',
      ipa: '/ˈbɑː.ɡɪn/',
      partOfSpeech: 'NOUN',
      definition: 'Something bought for less than the usual price.',
      sentence: 'She got a good deal. She paid only \$15 each.',
      audioTimestamp: Duration(minutes: 3, seconds: 55),
      duration: Duration(seconds: 5),
    ),
    VocabItem(
      id: 'u2_w7',
      word: 'on her way home',
      ipa: '/ɒn hɜːr weɪ həʊm/',
      partOfSpeech: 'IDIOM',
      definition: 'During the journey returning to her house.',
      sentence: 'On her way home, Sarah stopped at a convenience store to buy milk.',
      audioTimestamp: Duration(minutes: 4, seconds: 40),
      duration: Duration(seconds: 6),
    ),
    VocabItem(
      id: 'u2_w8',
      word: 'convenience store',
      ipa: '/kənˈviː.ni.əns stɔːr/',
      partOfSpeech: 'NOUN',
      definition: 'A small retail store stocking everyday grocery items.',
      sentence: 'She stopped at a local convenience store to buy milk for Bubba.',
      audioTimestamp: Duration(minutes: 5, seconds: 20),
      duration: Duration(seconds: 5),
    ),
    VocabItem(
      id: 'u2_w9',
      word: 'waiting at the door',
      ipa: '/ˈweɪ.tɪŋ æt ðə dɔːr/',
      partOfSpeech: 'PHRASE',
      definition: 'Staying near the entrance expecting someone to arrive.',
      sentence: 'When she got home at 11 AM, Bubba was waiting at the door.',
      audioTimestamp: Duration(minutes: 6, seconds: 5),
      duration: Duration(seconds: 6),
    ),
  ];

  // ⭐ 2. MINI-STORY PART A, PART B, PART C (ĐỂ CUES RỖNG ĐỂ PHÁT TRỌN VẸN AUDIO)
  static const List<MiniStoryTrack> unit02MiniStories = [
    MiniStoryTrack(
      partId: 'part_a',
      title: 'Part A',
      audioPath: 'assets/audio/unit_02/02_mini_story_a.mp3',
      cues: [],
    ),
    MiniStoryTrack(
      partId: 'part_b',
      title: 'Part B',
      audioPath: 'assets/audio/unit_02/02_mini_story_b.mp3',
      cues: [],
    ),
    MiniStoryTrack(
      partId: 'part_c',
      title: 'Part C',
      audioPath: 'assets/audio/unit_02/02_mini_story_c.mp3',
      cues: [],
    ),
  ];

  // ⭐ 3. KHỞI TẠO ĐỐI TƯỢNG UNIT 2 (CHUẨN HÓA CONSTRUCTOR MODEL)
  static const LessonUnit fullUnit2 = LessonUnit(
    id: 'unit_02_bubbas_food',
    title: "Unit 2: Bubba's Food",
    subtitle: "Thói quen sinh hoạt & Thì hiện tại đơn",
    storyAudioPath: "assets/audio/unit_02/01_story.mp3",
    transcriptPath: "assets/text/unit_02/transcript.txt",
    miniStories: unit02MiniStories,
    povAudioPath: null,
    vocabAudioPath: "assets/audio/unit_02/03_vocab.mp3",
    vocabList: _rawUnit02VocabList,
  );

  // ⭐ 4. DANH SÁCH TỪ VỰNG ĐÃ ĐỒNG BỘ MỐC THỜI GIAN TỪ JSON CALIBRATOR
  static final List<VocabItem> unit02VocabList = _applyVocabCalibration(
    _rawUnit02VocabList,
    unit02VocabCalibrationJson,
  );

  static const List<LessonUnit> roadmapUnits = [
    fullUnit2,
  ];
}

// =========================================================================
// 🛠️ BỘ DỮ LIỆU & HÀM ĐỒNG BỘ MỐC THỜI GIAN TỪ VỰNG (VOCAB SMART CALIBRATOR)
// Dán mảng JSON xuất từ công cụ căn chỉnh vào bên trong dấu ''' ... ''' bên dưới
// =========================================================================
const String unit02VocabCalibrationJson = '''
[

]
''';

List<VocabItem> _applyVocabCalibration(List<VocabItem> rawList, String jsonString) {
  if (jsonString.trim().isEmpty || jsonString.trim() == '[]') return rawList;

  try {
    final List<dynamic> parsedList = jsonDecode(jsonString);
    List<VocabItem> syncedList = [];
    int previousPauseEndMs = 0;

    for (int i = 0; i < rawList.length; i++) {
      if (i < parsedList.length) {
        final Map<String, dynamic> timeData = parsedList[i];
        final int audioEndMs = timeData['audioEnd_ms'] ?? 0;
        final int pauseEndMs = timeData['pauseEnd_ms'] ?? 0;

        final int startTimestampMs = previousPauseEndMs;
        final int durationMs = audioEndMs - startTimestampMs;
        final oldItem = rawList[i];

        syncedList.add(
          VocabItem(
            id: oldItem.id,
            word: oldItem.word,
            ipa: oldItem.ipa,
            partOfSpeech: oldItem.partOfSpeech,
            definition: oldItem.definition,
            sentence: oldItem.sentence,
            audioTimestamp: Duration(milliseconds: startTimestampMs),
            duration: Duration(milliseconds: durationMs > 0 ? durationMs : oldItem.duration.inMilliseconds),
          ),
        );

        previousPauseEndMs = pauseEndMs;
      } else {
        syncedList.add(rawList[i]);
      }
    }
    return syncedList;
  } catch (e) {
    debugPrint("⚠️ Lỗi đồng bộ JSON Từ vựng Unit 2: $e");
    return rawList;
  }
}