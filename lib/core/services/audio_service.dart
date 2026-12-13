import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:audio_session/audio_session.dart' as audio;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Messenger used to show a playback failure to the user even when the play call
/// comes from a background service instead of a screen.
final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

const String _playbackErrorText = 'مش قادر أشغّل الصوت، جرّب تاني';

/// Plays the adhan and the recitations inside the app.
///
/// The audio ships once, in android/app/src/main/res/raw, because the native
/// alarm service plays it from there. Flutter cannot read res/raw directly, so
/// the first time a track is played the native side copies it into the cache and
/// returns a path; that copy is deleted as soon as playback ends or is stopped,
/// so it never turns into a permanent 55 MB of cache.
class AudioService {
  static AudioService? _instance;
  static const MethodChannel _channel = MethodChannel('com.sakeena.sakeena/audio');

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completion;
  bool _isPlaying = false;
  String? _currentlyPlaying;
  String? _cachedPath;
  bool _sessionConfigured = false;

  /// True while the in-app player is playing. The app shows a stop button from this.
  final ValueNotifier<bool> playing = ValueNotifier<bool>(false);

  /// Set when a track could not be loaded or played.
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  AudioService._() {
    _player.setReleaseMode(ReleaseMode.stop);
    _player.setPlayerMode(PlayerMode.mediaPlayer);
    _player.onPlayerStateChanged.listen((state) {
      playing.value = state == PlayerState.playing;
    });
    // One listener for the whole lifetime. Adding a new one per play, as this used
    // to, meant state was reset several times over after a handful of plays.
    _completion = _player.onPlayerComplete.listen((_) => _onFinished());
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

      await session.setActive(true);
      _sessionConfigured = true;
      debugPrint('AudioService: Audio session configured for uninterrupted playback');
    } catch (e) {
      debugPrint('AudioService: Error configuring audio session: $e');
    }
  }

  /// Ask the native side for a playable path to a bundled res/raw track.
  /// Returns null when the resource is missing or the copy failed.
  Future<String?> _localCopy(String rawName) async {
    try {
      final path = await _channel.invokeMethod<String>('extractRawAudio', {'name': rawName});
      if (path == null || path.isEmpty) {
        debugPrint('AudioService: no path for $rawName');
        return null;
      }
      return path;
    } on PlatformException catch (e) {
      debugPrint('AudioService: extracting $rawName failed: $e');
      return null;
    } on MissingPluginException {
      // No native side (desktop or web build): nothing to play from.
      debugPrint('AudioService: no native audio channel for $rawName');
      return null;
    }
  }

  Future<void> _deleteCopy() async {
    final path = _cachedPath;
    _cachedPath = null;
    if (path == null) return;
    try {
      await _channel.invokeMethod<bool>('deleteCachedAudio', {'name': path.split('/').last});
    } catch (e) {
      // A leftover cache file is not worth bothering the user about.
      debugPrint('AudioService: could not delete cached copy: $e');
    }
  }

  void _reportFailure() {
    _isPlaying = false;
    _currentlyPlaying = null;
    playing.value = false;
    error.value = _playbackErrorText;
    appScaffoldMessengerKey.currentState
        ?.showSnackBar(const SnackBar(content: Text(_playbackErrorText)));
  }

  void _onFinished() {
    _isPlaying = false;
    _currentlyPlaying = null;
    playing.value = false;
    _deleteCopy();
  }

  Future<void> _play(String rawName, String label, {bool fullVolume = true}) async {
    await stop();
    await _configureAudioSession();
    if (fullVolume) {
      await _player.setVolume(1.0);
    }
    final path = await _localCopy(rawName);
    if (path == null) {
      _reportFailure();
      return;
    }
    _cachedPath = path;
    try {
      await _player.play(DeviceFileSource(path));
      _isPlaying = true;
      _currentlyPlaying = label;
      debugPrint('AudioService: playing $rawName from $path');
    } catch (e) {
      debugPrint('AudioService: playback failed for $rawName: $e');
      await _deleteCopy();
      _reportFailure();
    }
  }

  Future<void> playAdhan(String muezzinId) async {
    // nasser uses mp3, others use m4a
    final extension = const {'nasser', 'sabah', 'aaqib'}.contains(muezzinId) ? 'mp3' : 'm4a';
    await _play('${muezzinId}_adhan.$extension', 'adhan_$muezzinId');
  }

  Future<void> playRefaatAdhan() async {
    await _play(AppConstants.refaatAdhanFile, 'refaat_adhan');
  }

  Future<void> playMorningBroadcast() async {
    await _play(AppConstants.morningBroadcastFile, 'morning_broadcast');
  }

  Future<void> playPreMaghribQuran() async {
    await _play(AppConstants.preMaghribQuranFile, 'pre_maghrib_quran', fullVolume: false);
  }

  Future<void> playIftarCannon() async {
    await _play(AppConstants.iftarCannonFile, 'iftar_cannon', fullVolume: false);
  }

  Future<void> stop() async {
    playing.value = false;
    await _player.stop();
    _isPlaying = false;
    _currentlyPlaying = null;
    await _deleteCopy();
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
    _completion?.cancel();
    _deleteCopy();
    _player.dispose();
  }
}
