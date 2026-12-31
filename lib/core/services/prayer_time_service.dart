import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class PrayerTimeService {
  static PrayerTimeService? _instance;
  PrayerTimes? _prayerTimes;
  Coordinates? _coordinates;
  String? _cityName;
  String? _countryName;
  String _methodKey = 'egyptian';
  final Location _location = Location();

  PrayerTimeService._();

  static PrayerTimeService get instance {
    _instance ??= PrayerTimeService._();
    return _instance!;
  }

  Future<void> initialize() async {
    await _loadSavedLocation();
    if (_coordinates == null && _applySeededLocation()) {
      // Screenshot and test builds only: --dart-define=SEED_LAT=..&SEED_LNG=..
      // (or, on the web, ?lat=..&lng=..&city=..). A normal build has no seed,
      // so this changes nothing for Adam.
      _calculatePrayerTimes();
      return;
    }
    if (_coordinates == null) {
      final found = await updateLocation();
      if (!found) {
        debugPrint('PrayerTimeService: no location, times not available yet');
      }
    } else {
      _calculatePrayerTimes();
    }
  }

  /// Captured in main() before the router rewrites the URL, because by the time
  /// this service initialises the query string is gone on the web.
  static String _seedLat = '';
  static String _seedLng = '';
  static String _seedCity = '';

  /// Screenshot builds only: a fixed compass heading, so the qibla screen renders
  /// instead of waiting for a magnetometer the capture device does not have.
  static double? seedHeading;

  /// Call from main() with Uri.base to remember a test build's seeded location.
  static void seedFromUri(Uri uri) {
    // Test builds only, and only on the web: a phone install gets its location
    // from GPS, never from a URL. Guarding here means a deep link added later
    // cannot seed a city or a compass heading in a shipped build.
    if (!kIsWeb) return;
    final q = uri.queryParameters;
    if ((q['lat'] ?? '').isNotEmpty) _seedLat = q['lat']!;
    if ((q['lng'] ?? '').isNotEmpty) _seedLng = q['lng']!;
    if ((q['city'] ?? '').isNotEmpty) _seedCity = q['city']!;
    final h = double.tryParse(q['heading'] ?? '');
    if (h != null) seedHeading = h;
  }

  /// Applies a location handed in by a test build. Returns true when one was used.
  bool _applySeededLocation() {
    var lat = const String.fromEnvironment('SEED_LAT');
    var lng = const String.fromEnvironment('SEED_LNG');
    var city = const String.fromEnvironment('SEED_CITY');
    if (lat.isEmpty) lat = _seedLat;
    if (lng.isEmpty) lng = _seedLng;
    if (city.isEmpty) city = _seedCity;
    if (kIsWeb && (lat.isEmpty || lng.isEmpty)) {
      final q = Uri.base.queryParameters;
      lat = lat.isEmpty ? (q['lat'] ?? '') : lat;
      lng = lng.isEmpty ? (q['lng'] ?? '') : lng;
      city = city.isEmpty ? (q['city'] ?? '') : city;
    }
    final latD = double.tryParse(lat);
    final lngD = double.tryParse(lng);
    if (latD == null || lngD == null) return false;
    _coordinates = Coordinates(latD, lngD);
    _cityName = city.isEmpty ? 'القاهرة' : city;
    _countryName = 'مصر';
    _seeded = true;
    return true;
  }

  /// True once a test build's seeded location has been applied. initialize() can
  /// run more than once (main and the screens both call it), and a later run must
  /// not wipe the seeded city name with the empty saved one.
  bool _seeded = false;

  Future<void> _loadSavedLocation() async {
    if (_seeded) return;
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

  Future<bool> updateLocation() async {
    try {
      // Check if location service is enabled
      // Every call here can open a system dialog or wait on the GPS, and none of
      // them is under the app's control. Without a bound, a user who ignores the
      // dialog or a device with no fix leaves startup waiting forever, and nothing
      // gets armed. Each step is capped; on failure we fall through to "no
      // coordinates" and the app keeps working with whatever it has.
      bool serviceEnabled = await _location
          .serviceEnabled()
          .timeout(const Duration(seconds: 10));
      if (!serviceEnabled) {
        serviceEnabled = await _location
            .requestService()
            .timeout(const Duration(seconds: 20));
        if (!serviceEnabled) {
          return false;
        }
      }

      // Check permission
      PermissionStatus permission = await _location
          .hasPermission()
          .timeout(const Duration(seconds: 10));
      if (permission == PermissionStatus.denied) {
        permission = await _location
            .requestPermission()
            .timeout(const Duration(seconds: 20));
        if (permission != PermissionStatus.granted) {
          return false;
        }
      }

      // Get current location
      final locationData =
          await _location.getLocation().timeout(const Duration(seconds: 15));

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
    // A test build's seeded city wins, so a screenshot always shows a place name
    // even if a later settings reload clears the saved one.
    if ((_cityName == null || _cityName!.isEmpty) && _seedCity.isNotEmpty) {
      return '$_seedCity، مصر';
    }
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
