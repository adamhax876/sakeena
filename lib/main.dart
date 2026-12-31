import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/settings_provider.dart';
import 'core/constants/capture_flags.dart';
import 'core/services/prayer_time_service.dart';
import 'core/services/hijri_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/adhan_alarm_service.dart';
import 'core/services/foreground_notification_service.dart';
import 'features/home/home_screen.dart';
import 'features/prayer_times/prayer_times_screen.dart';
import 'features/tasbeeh/tasbeeh_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/quran/quran_screen.dart';
import 'features/azkar/azkar_screen.dart';
import 'features/azkar/azkar_after_prayer_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/ramadan/ramadan_1448_screen.dart';
import 'features/quran_khatm/quran_khatm_screen.dart';
import 'features/onboarding/permissions_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/qibla/qibla_screen.dart';
import 'core/services/native_audio_service.dart';
import 'core/services/audio_service.dart';
import 'core/services/native_adhan_scheduler.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  // Read a test build's seeded location before the router rewrites the URL.
  PrayerTimeService.seedFromUri(Uri.base);
  CaptureFlags.readFromUri(Uri.base);
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize date formatting for Arabic locale
  await initializeDateFormatting('ar', null);
  
  // Initialize services
  final settingsProvider = SettingsProvider();
  await settingsProvider.initialize();
  
  // Initialize notification service. A plugin that is missing or refuses on this
  // platform must not take the whole app down with it: the screens still work and
  // the user can still read prayer times, so log it and carry on.
  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    debugPrint('Main: notification service unavailable: $e');
  }

  // Initialize adhan alarm service
  try {
    await AdhanAlarmService.instance.initialize();
  } catch (e) {
    debugPrint('Main: adhan alarm service unavailable: $e');
  }
  
  // Check if permissions were granted before
  final prefs = await SharedPreferences.getInstance();
  final permissionsGranted = prefs.getBool('permissions_granted') ?? false;
  
  runApp(
    ChangeNotifierProvider.value(
      value: settingsProvider,
      child: SakeenaApp(
        settingsProvider: settingsProvider,
        showPermissions: !permissionsGranted,
      ),
    ),
  );
}

class SakeenaApp extends StatefulWidget {
  final SettingsProvider settingsProvider;
  final bool showPermissions;
  
  const SakeenaApp({
    super.key,
    required this.settingsProvider,
    required this.showPermissions,
  });

  @override
  State<SakeenaApp> createState() => _SakeenaAppState();
}

class _SakeenaAppState extends State<SakeenaApp> with WidgetsBindingObserver {
  late bool _showPermissions;
  bool _showSplash = true;
  
  @override
  void initState() {
    super.initState();
    _showPermissions = widget.showPermissions;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back to the app: recalculate today's times (the day may have changed)
  // and push the next 14 days of alarms again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_showPermissions && !_showSplash) {
      PrayerTimeService.instance.refreshPrayerTimes();
      _scheduleNativeAdhanAlarms();
      _scheduleRamadanAlarms();
      if (mounted) setState(() {});
    }
  }

  void _onSplashComplete() {
    setState(() {
      _showSplash = false;
    });
    if (!_showPermissions) {
      _initializeServices();
    }
  }

  Future<void> _initializeServices() async {
    // Arm everything first. The permission prompts at the end open system dialogs
    // whose await does not return until the user answers, and a user who dismisses
    // one must still get their alarms.

    // Initialize AdhanAlarmService FIRST (before scheduling alarms)
    await AdhanAlarmService.instance.initialize();
    
    // Initialize prayer time service
    await PrayerTimeService.instance.initialize();
    // Initialize hijri service
    HijriService.instance;
    // Schedule all notifications (for reminders, not adhan audio)
    await NotificationService.instance.scheduleAllNotifications(widget.settingsProvider);
    
    // Schedule adhan alarms using NATIVE Android AlarmManager for uninterruptible audio
    // This bypasses Dart callbacks entirely - AlarmManager → AdhanAlarmReceiver → AdhanAudioService
    await _scheduleNativeAdhanAlarms();
    
    // Schedule 7 AM broadcast alarm using native service
    await _scheduleNativeBroadcastAlarm();
    
    // Schedule reminder alarms (using AlarmManager for reliability)
    final fajr = PrayerTimeService.instance.fajr;
    final isRamadan = HijriService.instance.isRamadan;
    
    // Qiyam Al-Layl / Tahajjud Logic:
    // - In Ramadan: Tahajjud is enabled (same timing: 2hrs before Fajr)
    // - Outside Ramadan: Qiyam is enabled
    // Both use lastThirdReminder setting but with different labels
    // Tahajjud and Qiyam al-Layl are the same night reminder with two seasons:
    // Ramadan runs صلاة التهجد, the rest of the year runs قيام الليل. Only one
    // of them is ever active, and each has its own switch.
    final nightReminderOn = isRamadan
        ? widget.settingsProvider.tahajjudReminder
        : widget.settingsProvider.lastThirdReminder;
    if (fajr != null && nightReminderOn) {
      await AdhanAlarmService.instance.scheduleLastThirdAlarm(fajr, isRamadan: isRamadan);
    } else {
      await NativeAudioService.instance.cancelAlarm(710);
    }
    
    if (widget.settingsProvider.kahfReminder) {
      await AdhanAlarmService.instance.scheduleKahfAlarm();
    } else {
      await NativeAudioService.instance.cancelAlarm(720);
    }
    if (widget.settingsProvider.mondayFastingReminder) {
      await AdhanAlarmService.instance.scheduleMondayFastingAlarm();
    } else {
      await NativeAudioService.instance.cancelAlarm(730);
    }
    if (widget.settingsProvider.thursdayFastingReminder) {
      await AdhanAlarmService.instance.scheduleThursdayFastingAlarm();
    } else {
      await NativeAudioService.instance.cancelAlarm(740);
    }
    if (widget.settingsProvider.azkarAfterPrayer) {
      await AdhanAlarmService.instance.scheduleAzkarAlarms();
    } else {
      // Azkar uses one alarm per prayer, ids 750-754.
      for (var id = 750; id < 760; id++) {
        await NativeAudioService.instance.cancelAlarm(id);
      }
    }
    
    // Ramadan's own alarms (suhoor, pre-Maghrib Quran, iftar cannon)
    await _scheduleRamadanAlarms();
    
    // Cancel any existing static notification (ID 999) to avoid duplicates
    await NotificationService.instance.cancelNotification(999);
    
    // Save next prayer info to SharedPreferences for foreground service
    await PrayerTimeService.instance.saveNextPrayerInfo();
    
    // Start foreground service for real-time countdown updates (every second)
    debugPrint('Main: Initializing Foreground Service...');
    await ForegroundNotificationService.instance.initialize();
    debugPrint('Main: Starting Foreground Service...');
    await ForegroundNotificationService.instance.startService();
    debugPrint('Main: Foreground Service Started.');

    // Everything is armed. Only now ask, and re-arm whichever way it is answered.
    unawaited(_requestBatteryOptimizationAndRearm());

    if (mounted) setState(() {});
  }


  /// Ramadan's daily alarms: suhoor (fajr - 30 min), pre-Maghrib Quran
  /// (maghrib - 42:25) and the iftar cannon (maghrib - 10 s), armed for the whole
  /// month so they fire on days nobody opens the app. Outside Ramadan the same
  /// ranges are cleared. Kept separate from _initializeServices so the permission
  /// prompt and the resume path can re-arm without repeating the whole startup.
  Future<void> _scheduleRamadanAlarms() async {
    // Schedule Ramadan-specific alarms using NATIVE AlarmManager (most reliable)
    // Pre-Maghrib Quran: 44 minutes before Maghrib
    // Iftar Cannon: 10 seconds before Maghrib
    // Ramadan's two daily alarms are armed for the whole month, not just today,
    // so they fire on days Adam never opens the app. Each day gets its own alarm
    // id (762.. for pre-Maghrib, 800.. for the cannon) and its own Maghrib from
    // timesFor(), so the time follows the real sunset instead of drifting.
    final isRamadan = HijriService.instance.isRamadan;
    if (isRamadan) {
      final now = DateTime.now();
      final times = PrayerTimeService.instance;
      var armed = 0;
      for (var day = 0; day < 30; day++) {
        final dayTimes = times.timesFor(now.add(Duration(days: day)));
        final maghrib = dayTimes?.maghrib;
        if (maghrib == null) continue;
        final fajr = dayTimes?.fajr;
        if (fajr != null) {
          final suhoorTime = fajr.subtract(const Duration(minutes: 30));
          if (suhoorTime.isAfter(now)) {
            await NativeAudioService.instance
                .scheduleSuhoorAlarm(suhoorTime, alarmId: 830 + day);
            armed++;
          }
        }
        final quranTime = maghrib.subtract(const Duration(minutes: 42, seconds: 25));
        if (quranTime.isAfter(now)) {
          await NativeAudioService.instance
              .schedulePreMaghribQuranAlarm(quranTime, alarmId: 762 + day);
          armed++;
        }
        final cannonTime = maghrib.subtract(const Duration(seconds: 10));
        if (cannonTime.isAfter(now)) {
          await NativeAudioService.instance
              .scheduleIftarCannonAlarm(cannonTime, alarmId: 800 + day);
          armed++;
        }
      }
      debugPrint('Main: Armed $armed Ramadan alarms across the next 30 days');
    } else {
      // Outside Ramadan nothing should still be waiting to play.
      await NativeAudioService.instance.cancelAlarmRange(760, 791);
      await NativeAudioService.instance.cancelAlarmRange(800, 829);
      await NativeAudioService.instance.cancelAlarmRange(830, 859);
    }
  }

  /// Schedule native Android alarms for all prayer times.
  /// Uses AlarmManager → AdhanAlarmReceiver → AdhanAudioService for uninterruptible audio.
  Future<void> _scheduleNativeAdhanAlarms() => scheduleNativeAdhanWindow();

  /// Schedule native Android alarm for 7 AM morning broadcast.
  Future<void> _scheduleNativeBroadcastAlarm() async {
    try {
      if (!widget.settingsProvider.morningBroadcastEnabled) return;
      
      final now = DateTime.now();
      var broadcastTime = DateTime(now.year, now.month, now.day, 7, 0);
      
      // If 7 AM has passed today, schedule for tomorrow
      if (broadcastTime.isBefore(now)) {
        broadcastTime = broadcastTime.add(const Duration(days: 1));
      }
      
      await NativeAudioService.instance.scheduleBroadcastAlarm(broadcastTime);
      debugPrint('Main: Scheduled native broadcast alarm at $broadcastTime');
    } catch (e) {
      debugPrint('Main: Error scheduling native broadcast alarm: $e');
    }
  }

  /// Ask for the battery exemption and the exact-alarm permission, then arm again.
  /// Called only after everything is already armed, so an unanswered prompt can
  /// cost the exemption but never the alarms.
  Future<void> _requestBatteryOptimizationAndRearm() async {
    await _requestBatteryOptimization();
    try {
      await _scheduleNativeAdhanAlarms();
      await _scheduleRamadanAlarms();
    } catch (e) {
      debugPrint('Main: Re-arm after permission prompt failed: $e');
    }
  }

  Future<void> _requestBatteryOptimization() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyRequested = prefs.getBool('battery_optimization_requested') ?? false;

      if (alreadyRequested) return; // Already asked once, don't bother user again

      // Mark as requested before asking: an unanswered prompt must not make the
      // app ask again on every single launch.
      await prefs.setBool('battery_optimization_requested', true);

      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
      if (!batteryStatus.isGranted) {
        debugPrint('Main: Requesting battery optimization exemption...');
        await Permission.ignoreBatteryOptimizations
            .request()
            .timeout(const Duration(seconds: 20), onTimeout: () => batteryStatus);
      }

      // Also ensure exact alarm permission
      final alarmStatus = await Permission.scheduleExactAlarm.status;
      if (!alarmStatus.isGranted) {
        debugPrint('Main: Requesting exact alarm permission...');
        await Permission.scheduleExactAlarm
            .request()
            .timeout(const Duration(seconds: 20), onTimeout: () => alarmStatus);
      }
    } catch (e) {
      debugPrint('Main: Error requesting battery optimization: $e');
    }
  }


  void _onPermissionsComplete() {
    setState(() {
      _showPermissions = false;
    });
    _initializeServices();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        Widget homeScreen;
        
        if (_showSplash) {
          homeScreen = SplashScreen(onComplete: _onSplashComplete);
        } else if (_showPermissions) {
          homeScreen = PermissionsScreen(onComplete: _onPermissionsComplete);
        } else {
          homeScreen = const MainNavigationScreen();
        }
        
        return MaterialApp(
          scaffoldMessengerKey: appScaffoldMessengerKey,
          title: 'سكينة',
          debugShowCheckedModeBanner: false,
          theme: settings.currentTheme,
          locale: const Locale('ar', 'EG'),
          home: homeScreen,
          routes: {
            '/azkar': (context) => const AzkarScreen(),
            '/azkar_after_prayer': (context) => const AzkarAfterPrayerScreen(),
            '/calendar': (context) => const CalendarScreen(),
            '/ramadan1448': (context) => const Ramadan1448Screen(),
            '/quran_khatm': (context) => const QuranKhatmScreen(),
            '/quran': (context) => const QuranScreen(),
            '/tasbeeh': (context) => const TasbeehScreen(),
          },
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Stack(
                children: [
                  child!,
                  // Stop button for any audio played inside the app (adhan preview, broadcast...)
                  ValueListenableBuilder<bool>(
                    valueListenable: AudioService.instance.playing,
                    builder: (context, isPlaying, _) {
                      if (!isPlaying) return const SizedBox.shrink();
                      return Positioned(
                        left: 16,
                        bottom: 96,
                        child: Material(
                          color: Colors.red.shade700,
                          elevation: 6,
                          borderRadius: BorderRadius.circular(28),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: () => AudioService.instance.stop(),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.stop, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text('إيقاف الصوت',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  /// Which tab the app opens on. Always the home tab in a normal build: this
  /// only moves when a test passes --dart-define=INITIAL_TAB=settings (or, on
  /// the web, ?tab=settings in the URL). Used to take screenshots of the other
  /// tabs without driving the UI.
  int _currentIndex = _initialTabIndex();

  static int _initialTabIndex() {
    var raw = const String.fromEnvironment('INITIAL_TAB');
    if (raw.isEmpty && kIsWeb) {
      raw = Uri.base.queryParameters['tab'] ?? '';
    }
    return switch (raw) {
      'prayer' => 1,
      'qibla' => 2,
      'tasbeeh' => 3,
      'settings' => 4,
      _ => 0,
    };
  }

  // All screens including Qibla
  final List<Widget> _screens = const [
    HomeScreen(),
    PrayerTimesScreen(),
    QiblaScreen(),
    TasbeehScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.access_time_outlined),
              activeIcon: Icon(Icons.access_time_filled),
              label: 'الصلاة',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: 'القبلة',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.radio_button_checked_outlined),
              activeIcon: Icon(Icons.radio_button_checked),
              label: 'السبحة',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: 'الإعدادات',
            ),
          ],
        ),
      ),
    );
  }
}
