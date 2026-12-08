// Regression checks for the prayer-times spinner bug: the screen used to wait
// forever when the device never returned a location fix. These tests pin the
// promise that PrayerTimeService always ends up with times to show.

import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeena/core/services/prayer_time_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a fix that never arrives falls back to a known city instead of hanging',
      () async {
    SharedPreferences.setMockInitialValues({});
    final service = PrayerTimeService(
      locationResolver: () => Completer<Coordinates?>().future,
      locationTimeout: const Duration(milliseconds: 50),
    );

    await service.initialize().timeout(const Duration(seconds: 5));

    expect(service.prayerTimes, isNotNull);
    expect(service.isUsingFallbackCity, isTrue);
    expect(service.fajr, isNotNull);
    expect(service.isha, isNotNull);
    expect(service.locationName, isNotEmpty);
  });

  test('a fix that throws still leaves usable prayer times', () async {
    SharedPreferences.setMockInitialValues({});
    final service = PrayerTimeService(
      locationResolver: () async => throw StateError('no gps'),
      locationTimeout: const Duration(milliseconds: 50),
    );

    await service.initialize().timeout(const Duration(seconds: 5));

    expect(service.prayerTimes, isNotNull);
    expect(service.isUsingFallbackCity, isTrue);
  });

  test('a real fix is used and is not marked as the fallback', () async {
    SharedPreferences.setMockInitialValues({});
    final service = PrayerTimeService(
      locationResolver: () async => Coordinates(30.0444, 31.2357),
      locationTimeout: const Duration(milliseconds: 50),
    );

    await service.initialize();

    expect(service.prayerTimes, isNotNull);
    expect(service.coordinates, isNotNull);
    expect(service.isUsingFallbackCity, isFalse);
    expect(service.locationName, 'موقعك الحالي');
  });

  test('a saved location is used without asking the device', () async {
    SharedPreferences.setMockInitialValues({
      'latitude': 24.7136,
      'longitude': 46.6753,
      'city_name': 'الرياض',
    });
    var askedDevice = false;
    final service = PrayerTimeService(
      locationResolver: () async {
        askedDevice = true;
        return null;
      },
      locationTimeout: const Duration(milliseconds: 50),
    );

    await service.initialize();

    expect(askedDevice, isFalse);
    expect(service.prayerTimes, isNotNull);
    expect(service.isUsingFallbackCity, isFalse);
  });

  test('refresh with no fix keeps the times already on screen', () async {
    SharedPreferences.setMockInitialValues({});
    final service = PrayerTimeService(
      locationResolver: () => Completer<Coordinates?>().future,
      locationTimeout: const Duration(milliseconds: 50),
    );
    await service.initialize();
    final before = service.fajr;

    final refreshed = await service.updateLocation();

    expect(refreshed, isFalse);
    expect(service.prayerTimes, isNotNull);
    expect(service.fajr, before);
  });
}
