// Two-phase check that the tasbih counts survive the app process being killed
// and relaunched. The workflow runs phase "write", force-stops the app, then
// runs phase "verify" as a fresh process.
//
// Run locally:
//   flutter test integration_test/tasbih_persistence_test.dart -d <device> --dart-define=TASBIH_PHASE=write
//   adb shell am force-stop com.sakeena.sakeena
//   flutter test integration_test/tasbih_persistence_test.dart -d <device> --dart-define=TASBIH_PHASE=verify

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const phase = String.fromEnvironment('TASBIH_PHASE', defaultValue: 'write');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  if (phase == 'write') {
    testWidgets('phase 1: write the tasbih counts and this process id',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tasbeeh_count', 33);
      await prefs.setInt('tasbeeh_total', 99);
      await prefs.setInt('tasbeeh_dhikr_index', 2);
      await prefs.setInt('tasbeeh_test_pid', pid);
      expect(prefs.getInt('tasbeeh_count'), 33);
      expect(prefs.getInt('tasbeeh_test_pid'), pid);
    });
  } else {
    testWidgets('phase 2: counts survive the process being killed and relaunched',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final storedPid = prefs.getInt('tasbeeh_test_pid');
      expect(storedPid, isNotNull,
          reason: 'phase 1 never wrote its marker, so this check proves nothing');
      expect(pid == storedPid, isFalse,
          reason: 'same process as phase 1 (pid $pid); the app was not relaunched');

      expect(prefs.getInt('tasbeeh_count'), 33,
          reason: 'the count was lost when the process was killed');
      expect(prefs.getInt('tasbeeh_total'), 99,
          reason: 'the running total was lost when the process was killed');
      expect(prefs.getInt('tasbeeh_dhikr_index'), 2,
          reason: 'the dhikr index was lost when the process was killed');
    });
  }
}
