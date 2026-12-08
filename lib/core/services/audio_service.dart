import 'dart:async';

import 'package:flutter/foundation.dart';

import 'native_audio_service.dart';

/// In-app preview player.
///
/// The audio ships once, in `android/app/src/main/res/raw`, and this service
/// plays it through the same native MediaPlayer the alarm uses, so the preview
/// you hear in the app is exactly the sound the alarm will play.
class AudioService {
  static AudioService? _instance;
  bool _isPlaying = false;
  String? _currentlyPlaying;
  Timer? _poll;

  /// True while audio is playing. The app shows a stop button from this.
  final ValueNotifier<bool> playing = ValueNotifier<bool>(false);

  AudioService._();

  static AudioService get instance {
    _instance ??= AudioService._();
    return _instance!;
  }

  bool get isPlaying => _isPlaying;
  String? get currentlyPlaying => _currentlyPlaying;

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 1), (_) async {
      final stillPlaying = await NativeAudioService.instance.isPlaying();
      if (!stillPlaying) {
        _poll?.cancel();
        _poll = null;
        _isPlaying = false;
        _currentlyPlaying = null;
        playing.value = false;
      }
    });
  }

  Future<void> _play(String label, Future<void> Function() start) async {
    try {
      await stop();
      await start();
      _isPlaying = true;
      _currentlyPlaying = label;
      playing.value = true;
      _startPolling();
    } catch (e) {
      debugPrint('AudioService: error playing $label: $e');
    }
  }

  Future<void> playAdhan(String muezzinId) => _play(
        'adhan_$muezzinId',
        () => NativeAudioService.instance.playAdhan(muezzinId),
      );

  Future<void> playRefaatAdhan() => _play(
        'refaat_adhan',
        () => NativeAudioService.instance.playAdhan('refaat'),
      );

  Future<void> playMorningBroadcast() => _play(
        'morning_broadcast',
        () => NativeAudioService.instance.playMorningBroadcast(),
      );

  Future<void> playPreMaghribQuran() => _play(
        'pre_maghrib_quran',
        () => NativeAudioService.instance.playPreMaghribQuran(),
      );

  Future<void> playIftarCannon() => _play(
        'iftar_cannon',
        () => NativeAudioService.instance.playIftarCannon(),
      );

  Future<void> stop() async {
    _poll?.cancel();
    _poll = null;
    playing.value = false;
    _isPlaying = false;
    _currentlyPlaying = null;
    await NativeAudioService.instance.stop();
  }

  /// The native player has no pause; stopping is what the UI offers.
  Future<void> pause() => stop();

  Future<void> resume() async {
    debugPrint('AudioService: resume is not supported by the native player');
  }

  Future<void> setVolume(double volume) async {
    debugPrint('AudioService: setVolume is not supported by the native player');
  }

  void dispose() {
    _poll?.cancel();
    _poll = null;
    playing.dispose();
  }
}
