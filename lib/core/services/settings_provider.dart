import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'foreground_notification_service.dart';
import 'hijri_service.dart';

class SettingsProvider extends ChangeNotifier {
  late SharedPreferences _prefs;
  bool _isInitialized = false;

  // Theme Settings
  bool _darkMode = false;
  bool _ramadanMode = false;
  bool _autoRamadanMode = true;
  AppThemeType _selectedTheme = AppThemeType.classic;

  // Muezzin Settings
  String _selectedMuezzin = 'refaat';

  // Broadcast Settings
  bool _morningBroadcastEnabled = true;

  // Reminder Settings
  bool _mondayFastingReminder = true;
  bool _thursdayFastingReminder = true;
  bool _whiteDaysReminder = true;
  bool _kahfReminder = true;
  bool _lastThirdReminder = false;
  /// Ramadan-only companion of [_lastThirdReminder]: Tahajjud and Qiyam
  /// al-Layl never run at the same time, one belongs to Ramadan, the other to
  /// the rest of the year.
  bool _tahajjudReminder = true;
  bool _azkarAfterPrayer = true;

  // Location Settings
  String _calculationMethod = 'egyptian';
  
  // Notification Settings
  bool _persistentNotificationEnabled = true;

  // Getters
  bool get isInitialized => _isInitialized;
  bool get darkMode => _darkMode;
  bool get ramadanMode => _ramadanMode;
  bool get autoRamadanMode => _autoRamadanMode;
  AppThemeType get selectedTheme => _selectedTheme;
  String get selectedMuezzin => _selectedMuezzin;
  bool get morningBroadcastEnabled => _morningBroadcastEnabled;
  bool get mondayFastingReminder => _mondayFastingReminder;
  bool get thursdayFastingReminder => _thursdayFastingReminder;
  bool get whiteDaysReminder => _whiteDaysReminder;
  bool get kahfReminder => _kahfReminder;
  /// The night reminder that is actually active: Ramadan runs صلاة التهجد,
  /// the rest of the year runs قيام الليل. Callers that only need "is the night
  /// reminder on" use this and never see the season split.
  bool get lastThirdReminder =>
      HijriService.instance.isRamadan ? _tahajjudReminder : _lastThirdReminder;
  bool get qiyamReminder => _lastThirdReminder;
  bool get tahajjudReminder => _tahajjudReminder;
  bool get azkarAfterPrayer => _azkarAfterPrayer;
  String get calculationMethod => _calculationMethod;
  int get hijriAdjust => HijriService.adjustDays;
  bool get persistentNotificationEnabled => _persistentNotificationEnabled;

  // Computed Properties
  bool get isRamadanModeActive {
    // Check if simulation mode is on
    if (HijriService.isSimulatingRamadan) {
      return true;
    }
    if (_ramadanMode || _selectedTheme == AppThemeType.ramadan) {
      return true;
    }
    if (_autoRamadanMode) {
      return HijriService.instance.isRamadan;
    }
    return false;
  }

  ThemeData get currentTheme {
    // Since theme is auto-selected in _loadSettings when Ramadan starts,
    // just use the selected theme (which will be ramadan during Ramadan)
    if (_selectedTheme == AppThemeType.ramadan) {
      return AppTheme.ramadanTheme;
    }
    return AppTheme.getTheme(_selectedTheme, isDark: _darkMode);
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _loadSettings();
    _isInitialized = true;
    notifyListeners();
  }

  void _loadSettings() {
    _darkMode = _prefs.getBool(AppConstants.keyDarkMode) ?? false;
    _ramadanMode = _prefs.getBool(AppConstants.keyRamadanMode) ?? false;
    _autoRamadanMode = _prefs.getBool(AppConstants.keyAutoRamadanMode) ?? true;
    _selectedMuezzin = _prefs.getString(AppConstants.keySelectedMuezzin) ?? 'refaat';
    _morningBroadcastEnabled = _prefs.getBool(AppConstants.keyMorningBroadcastEnabled) ?? true;
    _mondayFastingReminder = _prefs.getBool(AppConstants.keyMondayFastingReminder) ?? true;
    _thursdayFastingReminder = _prefs.getBool(AppConstants.keyThursdayFastingReminder) ?? true;
    _whiteDaysReminder = _prefs.getBool(AppConstants.keyWhiteDaysReminder) ?? true;
    _kahfReminder = _prefs.getBool(AppConstants.keyKahfReminder) ?? true;
    _lastThirdReminder = _prefs.getBool(AppConstants.keyLastThirdReminder) ?? false;
    _tahajjudReminder = _prefs.getBool(AppConstants.keyTahajjudReminder) ?? true;
    _azkarAfterPrayer = _prefs.getBool(AppConstants.keyAzkarAfterPrayer) ?? true;
    _calculationMethod = _prefs.getString(AppConstants.keyCalculationMethod) ?? 'egyptian';
    HijriService.adjustDays = _prefs.getInt('hijri_adjust') ?? 0;
    
    // Load selected theme
    final themeIndex = _prefs.getInt(AppConstants.keySelectedTheme) ?? 0;
    if (themeIndex >= 0 && themeIndex < AppThemeType.values.length) {
      _selectedTheme = AppThemeType.values[themeIndex];
    }
    
    // Auto-select Ramadan theme when it's Ramadan (like user selected it manually)
    if (_autoRamadanMode && HijriService.instance.isRamadan) {
      // Save user's original theme if not already saved
      if (!_prefs.containsKey('pre_ramadan_theme')) {
        _prefs.setInt('pre_ramadan_theme', _selectedTheme.index);
      }
      // Switch to Ramadan theme
      _selectedTheme = AppThemeType.ramadan;
    } else if (!HijriService.instance.isRamadan && _prefs.containsKey('pre_ramadan_theme')) {
      // Ramadan is over, restore original theme
      final savedThemeIndex = _prefs.getInt('pre_ramadan_theme') ?? 0;
      if (savedThemeIndex >= 0 && savedThemeIndex < AppThemeType.values.length) {
        _selectedTheme = AppThemeType.values[savedThemeIndex];
      }
      // Clear the saved theme
      _prefs.remove('pre_ramadan_theme');
    }
  }

  // Setters with persistence
  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    await _prefs.setBool(AppConstants.keyDarkMode, value);
    notifyListeners();
  }

  Future<void> setRamadanMode(bool value) async {
    _ramadanMode = value;
    await _prefs.setBool(AppConstants.keyRamadanMode, value);
    notifyListeners();
  }

  Future<void> setAutoRamadanMode(bool value) async {
    _autoRamadanMode = value;
    await _prefs.setBool(AppConstants.keyAutoRamadanMode, value);
    notifyListeners();
  }

  Future<void> setSelectedTheme(AppThemeType theme) async {
    _selectedTheme = theme;
    await _prefs.setInt(AppConstants.keySelectedTheme, theme.index);
    notifyListeners();
  }

  Future<void> setSelectedMuezzin(String value) async {
    _selectedMuezzin = value;
    await _prefs.setString(AppConstants.keySelectedMuezzin, value);
    notifyListeners();
  }

  Future<void> setMorningBroadcastEnabled(bool value) async {
    _morningBroadcastEnabled = value;
    await _prefs.setBool(AppConstants.keyMorningBroadcastEnabled, value);
    notifyListeners();
  }

  Future<void> setMondayFastingReminder(bool value) async {
    _mondayFastingReminder = value;
    await _prefs.setBool(AppConstants.keyMondayFastingReminder, value);
    notifyListeners();
  }

  Future<void> setThursdayFastingReminder(bool value) async {
    _thursdayFastingReminder = value;
    await _prefs.setBool(AppConstants.keyThursdayFastingReminder, value);
    notifyListeners();
  }

  Future<void> setWhiteDaysReminder(bool value) async {
    _whiteDaysReminder = value;
    await _prefs.setBool(AppConstants.keyWhiteDaysReminder, value);
    notifyListeners();
  }

  Future<void> setKahfReminder(bool value) async {
    _kahfReminder = value;
    await _prefs.setBool(AppConstants.keyKahfReminder, value);
    notifyListeners();
  }

  Future<void> setLastThirdReminder(bool value) async {
    _lastThirdReminder = value;
    await _prefs.setBool(AppConstants.keyLastThirdReminder, value);
    notifyListeners();
  }

  Future<void> setTahajjudReminder(bool value) async {
    _tahajjudReminder = value;
    await _prefs.setBool(AppConstants.keyTahajjudReminder, value);
    notifyListeners();
  }

  Future<void> setAzkarAfterPrayer(bool value) async {
    _azkarAfterPrayer = value;
    await _prefs.setBool(AppConstants.keyAzkarAfterPrayer, value);
    notifyListeners();
  }

  Future<void> setCalculationMethod(String value) async {
    _calculationMethod = value;
    await _prefs.setString(AppConstants.keyCalculationMethod, value);
    notifyListeners();
  }

  Future<void> setHijriAdjust(int days) async {
    HijriService.adjustDays = days.clamp(-2, 2);
    await _prefs.setInt('hijri_adjust', HijriService.adjustDays);
    notifyListeners();
  }

  Future<void> setPersistentNotificationEnabled(bool value) async {
    _persistentNotificationEnabled = value;
    await _prefs.setBool('persistent_notification_enabled', value);
    
    if (value) {
      await ForegroundNotificationService.instance.startService();
    } else {
      await ForegroundNotificationService.instance.stopService();
    }
    
    notifyListeners();
  }
}
