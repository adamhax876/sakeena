import 'package:adhan/adhan.dart';
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class PrayerTimeService {
  static PrayerTimeService? _instance;
  PrayerTimes? _prayerTimes;
  Coordinates? _coordinates;
  String? _cityName;
  String? _countryName;
  final Location _location = Location();

  PrayerTimeService._();

  static PrayerTimeService get instance {
    _instance ??= PrayerTimeService._();
    return _instance!;
  }

  Future<void> initialize() async {
    await _loadSavedLocation();
    if (_coordinates == null) {
      await updateLocation();
    } else {
      _calculatePrayerTimes();
    }
  }

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(AppConstants.keyLatitude);
    final lng = prefs.getDouble(AppConstants.keyLongitude);
    _cityName = prefs.getString(AppConstants.keyCityName);
    _countryName = prefs.getString(AppConstants.keyCountryName);
    
    if (lat != null && lng != null) {
      _coordinates = Coordinates(lat, lng);
    }
  }

  Future<void> _saveLocation() async {
    if (_coordinates == null) return;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.keyLatitude, _coordinates!.latitude);
    await prefs.setDouble(AppConstants.keyLongitude, _coordinates!.longitude);
    if (_cityName != null) {
      await prefs.setString(AppConstants.keyCityName, _cityName!);
    }
    if (_countryName != null) {
      await prefs.setString(AppConstants.keyCountryName, _countryName!);
    }
  }

  Future<bool> updateLocation() async {
    try {
      // Check if location service is enabled
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          return false;
        }
      }

      // Check permission
      PermissionStatus permission = await _location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await _location.requestPermission();
        if (permission != PermissionStatus.granted) {
          return false;
        }
      }

      // Get current location
      final locationData = await _location.getLocation();

      if (locationData.latitude == null || locationData.longitude == null) {
        return false;
      }

      _coordinates = Coordinates(locationData.latitude!, locationData.longitude!);
      
      // Set a default city name (geocoding removed for simplicity)
      _cityName = 'موقعك الحالي';
      _countryName = '';

      await _saveLocation();
      _calculatePrayerTimes();
      return true;
    } catch (e) {
      return false;
    }
  }

  void _calculatePrayerTimes() {
    if (_coordinates == null) return;

    final params = CalculationMethod.egyptian.getParameters();
    params.madhab = Madhab.shafi;
    
    final date = DateComponents.from(DateTime.now());
    _prayerTimes = PrayerTimes(_coordinates!, date, params);
  }

  PrayerTimes? get prayerTimes => _prayerTimes;
  
  String? get cityName => _cityName;
  
  String? get countryName => _countryName;
  
  Coordinates? get coordinates => _coordinates;

  String get locationName {
    if (_cityName != null && _cityName!.isNotEmpty && _countryName != null && _countryName!.isNotEmpty) {
      return '$_cityName، $_countryName';
    } else if (_cityName != null && _cityName!.isNotEmpty) {
      return _cityName!;
    } else if (_coordinates != null) {
      return 'Lat: ${_coordinates!.latitude.toStringAsFixed(2)}, Lng: ${_coordinates!.longitude.toStringAsFixed(2)}';
    }
    return 'موقع غير محدد';
  }

  DateTime? get fajr => _prayerTimes?.fajr;
  DateTime? get sunrise => _prayerTimes?.sunrise;
  DateTime? get dhuhr => _prayerTimes?.dhuhr;
  DateTime? get asr => _prayerTimes?.asr;
  DateTime? get maghrib => _prayerTimes?.maghrib;
  DateTime? get isha => _prayerTimes?.isha;

  String? get currentPrayer {
    if (_prayerTimes == null) return null;
    final now = DateTime.now();
    
    if (now.isBefore(_prayerTimes!.fajr)) return 'isha';
    if (now.isBefore(_prayerTimes!.sunrise)) return 'fajr';
    if (now.isBefore(_prayerTimes!.dhuhr)) return 'sunrise';
    if (now.isBefore(_prayerTimes!.asr)) return 'dhuhr';
    if (now.isBefore(_prayerTimes!.maghrib)) return 'asr';
    if (now.isBefore(_prayerTimes!.isha)) return 'maghrib';
    return 'isha';
  }

  String? get nextPrayer {
    if (_prayerTimes == null) return null;
    final now = DateTime.now();
    
    if (now.isBefore(_prayerTimes!.fajr)) return 'fajr';
    if (now.isBefore(_prayerTimes!.sunrise)) return 'sunrise';
    if (now.isBefore(_prayerTimes!.dhuhr)) return 'dhuhr';
    if (now.isBefore(_prayerTimes!.asr)) return 'asr';
    if (now.isBefore(_prayerTimes!.maghrib)) return 'maghrib';
    if (now.isBefore(_prayerTimes!.isha)) return 'isha';
    return 'fajr'; // Next day's Fajr
  }

  DateTime? get nextPrayerTime {
    final next = nextPrayer;
    if (next == null || _prayerTimes == null) return null;
    
    switch (next) {
      case 'fajr':
        final fajrTime = _prayerTimes!.fajr;
        if (DateTime.now().isAfter(fajrTime)) {
          // Return tomorrow's Fajr
          return fajrTime.add(const Duration(days: 1));
        }
        return fajrTime;
      case 'sunrise':
        return _prayerTimes!.sunrise;
      case 'dhuhr':
        return _prayerTimes!.dhuhr;
      case 'asr':
        return _prayerTimes!.asr;
      case 'maghrib':
        return _prayerTimes!.maghrib;
      case 'isha':
        return _prayerTimes!.isha;
      default:
        return null;
    }
  }

  Duration? get timeUntilNextPrayer {
    final nextTime = nextPrayerTime;
    if (nextTime == null) return null;
    return nextTime.difference(DateTime.now());
  }

  // Get Qibla direction
  double? get qiblaDirection {
    if (_coordinates == null) return null;
    final qibla = Qibla(_coordinates!);
    return qibla.direction;
  }

  // Refresh prayer times for a new day
  void refreshPrayerTimes() {
    _calculatePrayerTimes();
  }

  // Get all prayer times as a map
  Map<String, DateTime?> getAllPrayerTimes() {
    return {
      'fajr': fajr,
      'sunrise': sunrise,
      'dhuhr': dhuhr,
      'asr': asr,
      'maghrib': maghrib,
      'isha': isha,
    };
  }
  
  // Save next prayer info to SharedPreferences for foreground service access
  Future<void> saveNextPrayerInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final next = nextPrayer;
    final nextTime = nextPrayerTime;
    
    if (next != null && nextTime != null) {
      await prefs.setString('next_prayer_name', next);
      await prefs.setInt('next_prayer_time', nextTime.millisecondsSinceEpoch);
    }
  }
}
