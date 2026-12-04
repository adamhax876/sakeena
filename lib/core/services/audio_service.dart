import 'package:audioplayers/audioplayers.dart';
import 'package:audio_session/audio_session.dart' as audio;
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';

class AudioService {
  static AudioService? _instance;
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  String? _currentlyPlaying;
  bool _sessionConfigured = false;

  /// True while the in-app player is playing. The app shows a stop button from this.
  final ValueNotifier<bool> playing = ValueNotifier<bool>(false);

  AudioService._() {
    // Configure audio player for background playback and focus retention
    _player.setReleaseMode(ReleaseMode.stop);
    _player.setPlayerMode(PlayerMode.mediaPlayer);
    _player.onPlayerStateChanged.listen((state) {
      playing.value = state == PlayerState.playing;
    });
  }

  static AudioService get instance {
    _instance ??= AudioService._();
    return _instance!;
  }

  bool get isPlaying => _isPlaying;
  String? get currentlyPlaying => _currentlyPlaying;

  /// Configure audio session for uninterrupted playback
  Future<void> _configureAudioSession() async {
    if (_sessionConfigured) return;
    
    try {
      final session = await audio.AudioSession.instance;
      await session.configure(audio.AudioSessionConfiguration(
        avAudioSessionCategory: audio.AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: audio.AVAudioSessionCategoryOptions.duckOthers,
        avAudioSessionMode: audio.AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy: audio.AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: audio.AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: const audio.AndroidAudioAttributes(
          contentType: audio.AndroidAudioContentType.music,
          flags: audio.AndroidAudioFlags.none,
          usage: audio.AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: audio.AndroidAudioFocusGainType.gainTransientMayDuck,
        androidWillPauseWhenDucked: false,
      ));
      
      // Request audio focus
      await session.setActive(true);
      _sessionConfigured = true;
      debugPrint('AudioService: Audio session configured for uninterrupted playback');
    } catch (e) {
      debugPrint('AudioService: Error configuring audio session: $e');
    }
  }

  Future<void> playAdhan(String muezzinId) async {
    try {
      await stop();
      await _configureAudioSession();
      // Set volume to maximum
      await _player.setVolume(1.0);
      // Path relative to assets folder for AssetSource
      // nasser uses mp3, others use m4a
      final extension = const {'nasser', 'sabah', 'aaqib'}.contains(muezzinId) ? 'mp3' : 'm4a';
      final path = 'audio/muezzins/${muezzinId}_adhan.$extension';
      debugPrint('Playing adhan from path: $path');
      await _player.play(AssetSource(path));
      _isPlaying = true;
      _currentlyPlaying = 'adhan_$muezzinId';
      
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentlyPlaying = null;
      });
    } catch (e) {
      debugPrint('Error playing adhan: $e');
    }
  }

  Future<void> playRefaatAdhan() async {
    try {
      await stop();
      await _configureAudioSession();
      await _player.setVolume(1.0);
      final path = 'audio/refaat/${AppConstants.refaatAdhanFile}';
      debugPrint('Playing Refaat adhan from path: $path');
      await _player.play(AssetSource(path));
      _isPlaying = true;
      _currentlyPlaying = 'refaat_adhan';
      
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentlyPlaying = null;
      });
    } catch (e) {
      debugPrint('Error playing Refaat adhan: $e');
    }
  }

  Future<void> playMorningBroadcast() async {
    try {
      await stop();
      await _configureAudioSession();
      await _player.setVolume(1.0);
      final path = 'audio/refaat/${AppConstants.morningBroadcastFile}';
      debugPrint('Playing morning broadcast from path: $path');
      await _player.play(AssetSource(path));
      _isPlaying = true;
      _currentlyPlaying = 'morning_broadcast';
      
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentlyPlaying = null;
      });
    } catch (e) {
      debugPrint('Error playing morning broadcast: $e');
    }
  }

  Future<void> playPreMaghribQuran() async {
    try {
      await stop();
      await _configureAudioSession();
      final path = 'audio/refaat/${AppConstants.preMaghribQuranFile}';
      debugPrint('Playing pre-Maghrib Quran from path: $path');
      await _player.play(AssetSource(path));
      _isPlaying = true;
      _currentlyPlaying = 'pre_maghrib_quran';
      
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentlyPlaying = null;
      });
    } catch (e) {
      debugPrint('Error playing pre-Maghrib Quran: $e');
    }
  }

  Future<void> playIftarCannon() async {
    try {
      await stop();
      await _configureAudioSession();
      final path = 'audio/refaat/${AppConstants.iftarCannonFile}';
      debugPrint('Playing iftar cannon from path: $path');
      await _player.play(AssetSource(path));
      _isPlaying = true;
      _currentlyPlaying = 'iftar_cannon';
      
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentlyPlaying = null;
      });
    } catch (e) {
      debugPrint('Error playing iftar cannon: $e');
    }
  }

  Future<void> stop() async {
    playing.value = false;
    await _player.stop();
    _isPlaying = false;
    _currentlyPlaying = null;
  }

  Future<void> pause() async {
    await _player.pause();
    _isPlaying = false;
  }

  Future<void> resume() async {
    await _player.resume();
    _isPlaying = true;
  }

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  void dispose() {
    _player.dispose();
  }
}
