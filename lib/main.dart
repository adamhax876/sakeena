import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/settings_provider.dart';
import 'core/services/prayer_time_service.dart';
import 'core/services/hijri_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/adhan_alarm_service.dart';
import 'core/services/background_notification_service.dart';
import 'core/services/foreground_notification_service.dart';
import 'features/home/home_screen.dart';
import 'features/prayer_times/prayer_times_screen.dart';
import 'features/tasbeeh/tasbeeh_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/azkar/azkar_screen.dart';
import 'features/azkar/azkar_after_prayer_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/quran_khatm/quran_khatm_screen.dart';
import 'features/onboarding/permissions_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/qibla/qibla_screen.dart';
import 'core/services/native_audio_service.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize date formatting for Arabic locale
  await initializeDateFormatting('ar', null);
  
  // Initialize services
  final settingsProvider = SettingsProvider();
  await settingsProvider.initialize();
  
  // Initialize notification service
  await NotificationService.instance.initialize();
  
  // Initialize adhan alarm service
  await AdhanAlarmService.instance.initialize();
  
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

class _SakeenaAppState extends State<SakeenaApp> {
  late bool _showPermissions;
  bool _showSplash = true;
  
  @override
  void initState() {
    super.initState();
    _showPermissions = widget.showPermissions;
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
    // Request battery optimization exemption on every app start
    await _requestBatteryOptimization();
    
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
    if (fajr != null && widget.settingsProvider.lastThirdReminder) {
      await AdhanAlarmService.instance.scheduleLastThirdAlarm(fajr, isRamadan: isRamadan);
    }
    
    if (widget.settingsProvider.kahfReminder) {
      await AdhanAlarmService.instance.scheduleKahfAlarm();
    }
    if (widget.settingsProvider.mondayFastingReminder) {
      await AdhanAlarmService.instance.scheduleMondayFastingAlarm();
    }
    if (widget.settingsProvider.thursdayFastingReminder) {
      await AdhanAlarmService.instance.scheduleThursdayFastingAlarm();
    }
    if (widget.settingsProvider.azkarAfterPrayer) {
      await AdhanAlarmService.instance.scheduleAzkarAlarms();
    }
    
    // Schedule Ramadan-specific alarms using NATIVE AlarmManager (most reliable)
    // Pre-Maghrib Quran: 44 minutes before Maghrib
    // Iftar Cannon: 10 seconds before Maghrib
    if (isRamadan) {
      final maghrib = PrayerTimeService.instance.maghrib;
      if (maghrib != null) {
        // Pre-Maghrib Quran: 42 minutes 25 seconds before Maghrib
        final quranTime = maghrib.subtract(const Duration(minutes: 42, seconds: 25));
        if (quranTime.isAfter(DateTime.now())) {
          await NativeAudioService.instance.schedulePreMaghribQuranAlarm(quranTime);
          debugPrint('Main: Scheduled native Pre-Maghrib Quran alarm at $quranTime');
        }
        
        // Iftar Cannon: 10 seconds before Maghrib
        final cannonTime = maghrib.subtract(const Duration(seconds: 10));
        if (cannonTime.isAfter(DateTime.now())) {
          await NativeAudioService.instance.scheduleIftarCannonAlarm(cannonTime);
          debugPrint('Main: Scheduled native Iftar Cannon alarm at $cannonTime');
        }
      }
    }
    
    // Cancel any existing static notification (ID 999) to avoid duplicates
    await NotificationService.instance.cancelNotification(999);
    
    // Save next prayer info to SharedPreferences for foreground service
    await PrayerTimeService.instance.saveNextPrayerInfo();
    
    // Start foreground service for real-time countdown updates (every second)
    print('Main: Initializing Foreground Service...');
    await ForegroundNotificationService.instance.initialize();
    print('Main: Starting Foreground Service...');
    await ForegroundNotificationService.instance.startService();
    print('Main: Foreground Service Started.');
    
    if (mounted) setState(() {});
  }

  /// Schedule native Android alarms for all prayer times.
  /// Uses AlarmManager → AdhanAlarmReceiver → AdhanAudioService for uninterruptible audio.
  Future<void> _scheduleNativeAdhanAlarms() async {
    try {
      final prayers = [
        ('fajr', PrayerTimeService.instance.fajr, 1),
        ('dhuhr', PrayerTimeService.instance.dhuhr, 2),
        ('asr', PrayerTimeService.instance.asr, 3),
        ('maghrib', PrayerTimeService.instance.maghrib, 4),
        ('isha', PrayerTimeService.instance.isha, 5),
      ];
      
      // Native code reads this to know if Maghrib should use the Ramadan voice.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_ramadan_today', HijriService.instance.isRamadan);

      for (final prayer in prayers) {
        final time = prayer.$2;
        if (time != null && time.isAfter(DateTime.now())) {
          await NativeAudioService.instance.scheduleAdhanAlarm(time, prayer.$3);
          debugPrint('Main: Scheduled native adhan for ${prayer.$1} at $time');
        }
      }
    } catch (e) {
      debugPrint('Main: Error scheduling native adhan alarms: $e');
    }
  }
  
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

  /// Request battery optimization exemption ONCE only (store in prefs)
  Future<void> _requestBatteryOptimization() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyRequested = prefs.getBool('battery_optimization_requested') ?? false;
      
      if (alreadyRequested) return; // Already asked once, don't bother user again
      
      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
      if (!batteryStatus.isGranted) {
        debugPrint('Main: Requesting battery optimization exemption...');
        await Permission.ignoreBatteryOptimizations.request();
      }
      
      // Also ensure exact alarm permission
      final alarmStatus = await Permission.scheduleExactAlarm.status;
      if (!alarmStatus.isGranted) {
        debugPrint('Main: Requesting exact alarm permission...');
        await Permission.scheduleExactAlarm.request();
      }
      
      // Mark as requested so we don't ask again
      await prefs.setBool('battery_optimization_requested', true);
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
          title: 'سكينة',
          debugShowCheckedModeBanner: false,
          theme: settings.currentTheme,
          locale: const Locale('ar', 'EG'),
          home: homeScreen,
          routes: {
            '/azkar': (context) => const AzkarScreen(),
            '/azkar_after_prayer': (context) => const AzkarAfterPrayerScreen(),
            '/calendar': (context) => const CalendarScreen(),
            '/quran_khatm': (context) => const QuranKhatmScreen(),
          },
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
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
  int _currentIndex = 0;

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
