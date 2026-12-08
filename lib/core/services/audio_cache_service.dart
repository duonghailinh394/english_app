class AudioCacheService {
  static final Set<String> _preloadedAudioKeys = {};
  static bool _isEngineInitialized = false;

  static Future<void> initEngine() async {
    if (_isEngineInitialized) return;
    try {
      _isEngineInitialized = true;
    } catch (_) {}
  }

  static Future<void> prefetchAudios(List<String> audioIdentifiers) async {
    if (!_isEngineInitialized) await initEngine();

    for (var id in audioIdentifiers) {
      if (!_preloadedAudioKeys.contains(id)) {
        await Future.delayed(const Duration(milliseconds: 20));
        _preloadedAudioKeys.add(id);
      }
    }
  }

  static bool isAudioPrecached(String id) {
    return _preloadedAudioKeys.contains(id);
  }

  static void clearCache() {
    _preloadedAudioKeys.clear();
  }
}