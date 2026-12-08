import 'package:adhan/adhan.dart';
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Where a coordinate fix comes from. Injected so the fallback path can be
/// tested without a device.
typedef CoordinatesResolver = Future<Coordinates?> Function();

class PrayerTimeService {
  PrayerTimeService({
    CoordinatesResolver? locationResolver,
    this.locationTimeout = const Duration(seconds: 8),
  }) : _resolveLocation = locationResolver ?? _resolveDeviceLocation;

  static PrayerTimeService? _instance;
  PrayerTimes? _prayerTimes;
  Coordinates? _coordinates;
  String? _cityName;
  String? _countryName;
  String _methodKey = 'egyptian';
  static final Location _location = Location();
  final CoordinatesResolver _resolveLocation;

  /// How long we wait for a device fix before falling back to a known city.
  /// A fix that never arrives used to leave the prayer times screen on a
  /// spinner forever; the wait is bounded now.
  final Duration locationTimeout;

  bool _usingFallbackCity = false;

  static PrayerTimeService get instance {
    _instance ??= PrayerTimeService();
    return _instance!;
  }

  /// True when the times shown come from the built-in fallback city because
  /// no device fix arrived.
  bool get isUsingFallbackCity => _usingFallbackCity;

  Future<void> initialize() async {
    await _loadSavedLocation();
    if (_coordinates == null) {
      final fixed = await _tryLiveLocation();
      if (!fixed) {
        applyFallbackCity();
      }
    } else {
      _calculatePrayerTimes();
    }
  }

  /// Last resort so the screen always has times to show. Kept in memory only:
  /// it does not overwrite a real saved location.
  void applyFallbackCity() {
    _coordinates = Coordinates(
      AppConstants.fallbackLatitude,
      AppConstants.fallbackLongitude,
    );
    _cityName = AppConstants.fallbackCityName;
    _countryName = '';
    _usingFallbackCity = true;
    _calculatePrayerTimes();
  }

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(AppConstants.keyLatitude);
    final lng = prefs.getDouble(AppConstants.keyLongitude);
    _methodKey = prefs.getString(AppConstants.keyCalculationMethod) ?? 'egyptian';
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

  /// One bounded attempt at a device fix. Never hangs, never throws.
  Future<bool> _tryLiveLocation() async {
    try {
      final fix = await _resolveLocation().timeout(locationTimeout);
      if (fix == null) {
        return false;
      }
      _coordinates = fix;
      // Geocoding removed for simplicity; the card says the fix is current.
      _cityName = 'موقعك الحالي';
      _countryName = '';
      _usingFallbackCity = false;
      await _saveLocation();
      _calculatePrayerTimes();
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<Coordinates?> _resolveDeviceLocation() async {
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        return null;
      }
    }

    PermissionStatus permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
      if (permission != PermissionStatus.granted) {
        return null;
      }
    }

    final locationData = await _location.getLocation();
    if (locationData.latitude == null || locationData.longitude == null) {
      return null;
    }
    return Coordinates(locationData.latitude!, locationData.longitude!);
  }

  /// Asks the device for a fresh fix. When none arrives the existing times are
  /// kept, and the fallback city is applied if there was nothing to keep.
  Future<bool> updateLocation() async {
    final fixed = await _tryLiveLocation();
    if (fixed) {
      return true;
    }
    if (_coordinates == null) {
      applyFallbackCity();
    }
    return false;
  }

  void _calculatePrayerTimes() {
    if (_coordinates == null) return;

    _prayerTimes = timesFor(DateTime.now());
  }

  CalculationParameters _params() {
    final method = switch (_methodKey) {
      'umm_al_qura' => CalculationMethod.umm_al_qura,
      'muslim_world_league' => CalculationMethod.muslim_world_league,
      'karachi' => CalculationMethod.karachi,
      'dubai' => CalculationMethod.dubai,
      'kuwait' => CalculationMethod.kuwait,
      'qatar' => CalculationMethod.qatar,
      _ => CalculationMethod.egyptian,
    };
    final params = method.getParameters();
    params.madhab = Madhab.shafi;
    return params;
  }

  /// Prayer times for any day (used to schedule alarms days ahead).
  PrayerTimes? timesFor(DateTime day) {
    if (_coordinates == null) return null;
    return PrayerTimes(_coordinates!, DateComponents.from(day), _params());
  }

  /// Call after the calculation method setting changes.
  Future<void> reloadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _methodKey = prefs.getString(AppConstants.keyCalculationMethod) ?? 'egyptian';
    _calculatePrayerTimes();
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
          return timesFor(DateTime.now().add(const Duration(days: 1)))?.fajr ??
              fajrTime.add(const Duration(days: 1));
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
