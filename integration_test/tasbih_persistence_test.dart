// Two-phase check that the tasbih counter survives the app process being
// killed and relaunched.
//
// Phase "write" taps the real TasbeehScreen counter, so the screen's own
// _increment() and _save() run and write the counts to shared_preferences.
// The workflow then force-stops the app and starts a fresh process.
//
// Phase "verify" runs in that fresh process and builds TasbeehScreen again.
// The screen loads its saved state in initState through _loadSaved(), so the
// number on screen proves the count came back from disk in a new process.
//
// Both phases go through `flutter drive` rather than `flutter test`: the
// flutter tool uninstalls the app after a `flutter test` run, which wipes the
// saved counts before they can be read back.
//
// Run locally:
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/tasbih_persistence_test.dart -d <device> \
//     --dart-define=TASBIH_PHASE=write --keep-app-running
//   adb shell am force-stop com.sakeena.sakeena
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/tasbih_persistence_test.dart -d <device> \
//     --dart-define=TASBIH_PHASE=verify --keep-app-running

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sakeena/features/tasbeeh/tasbeeh_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const phase = String.fromEnvironment('TASBIH_PHASE', defaultValue: 'write');

// How many taps phase 1 makes. Deliberately not 0 and not the default target,
// so a screen that never loaded anything cannot pass by accident.
const taps = 7;

/// flutter_animate fades and scales the screen in over a few hundred
/// milliseconds. pumpAndSettle can wait forever on repeating animations, so
/// pump a fixed set of frames instead.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The tasbih screen's Column overflows by 22px on a 320x560 dp emulator
/// screen, which is a real layout finding reported separately. Give both
/// phases a standard phone viewport so this check measures whether the count
/// survives a restart, not whether the screen fits the emulator.
void useStandardViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Layout guard: the tasbih screen must fit a small phone without a
  // RenderFlex overflow. It used to overflow by 22px at 320x560 dp, which is
  // a real defect on small screens, not a test artefact.
  testWidgets('the tasbih screen fits a 320x560 dp screen without overflowing',
      (tester) async {
    tester.view.physicalSize = const Size(640, 1120);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: TasbeehScreen()));
    await pumpFrames(tester);

    final overflow = tester.takeException();
    expect(overflow, isNull,
        reason: 'the tasbih screen overflowed a 320x560 dp screen: $overflow');
    expect(
        find.byWidgetPredicate(
            (w) => w is Text && RegExp(r'^\d+$').hasMatch(w.data ?? '')),
        findsOneWidget,
        reason: 'the counter is not on screen at 320x560 dp');
  });

  if (phase == 'write') {
    testWidgets('phase 1: tap the counter on the real screen and let it save',
        (tester) async {
      useStandardViewport(tester);
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      await tester.pumpWidget(const MaterialApp(home: TasbeehScreen()));
      await pumpFrames(tester);

      expect(find.text('0'), findsOneWidget,
          reason: 'the screen did not start from an empty counter');

      for (var i = 0; i < taps; i++) {
        // The number sits in the middle of the 200x200 tap target, so tapping
        // its centre is a tap on the counter itself.
        await tester.tapAt(tester.getCenter(find.text('$i')));
        await tester.pump(const Duration(milliseconds: 250));
      }
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('$taps'), findsOneWidget,
          reason: 'the counter did not show $taps after $taps taps');
      expect(find.text('المجموع: $taps'), findsOneWidget,
          reason: 'the running total did not follow the taps');

      // _save() is fire and forget, so give the platform channel time to flush
      // before the counts are read back from disk.
      await Future<void>.delayed(const Duration(seconds: 2));
      await prefs.reload();
      expect(prefs.getInt('tasbeeh_count'), taps,
          reason: 'the screen counted to $taps but tasbeeh_count was not saved');
      expect(prefs.getInt('tasbeeh_total'), taps,
          reason: 'the screen counted to $taps but tasbeeh_total was not saved');

      await prefs.setInt('tasbeeh_test_pid', pid);
      await Future<void>.delayed(const Duration(seconds: 1));

      // ignore: avoid_print
      print('PHASE1 pid=$pid tasbeeh_count=${prefs.getInt('tasbeeh_count')} '
          'tasbeeh_total=${prefs.getInt('tasbeeh_total')}');
    });
  } else {
    testWidgets('phase 2: a fresh process shows the saved count',
        (tester) async {
      useStandardViewport(tester);
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final storedPid = prefs.getInt('tasbeeh_test_pid');
      // ignore: avoid_print
      print('PHASE2 pid=$pid storedPid=$storedPid '
          'tasbeeh_count=${prefs.getInt('tasbeeh_count')} '
          'tasbeeh_total=${prefs.getInt('tasbeeh_total')}');

      expect(storedPid, isNotNull,
          reason: 'phase 1 never wrote its marker, so this check proves nothing');
      expect(pid == storedPid, isFalse,
          reason: 'same process as phase 1 (pid $pid); the app was not relaunched');
      expect(prefs.getInt('tasbeeh_count'), taps,
          reason: 'tasbeeh_count did not survive the process being killed');
      expect(prefs.getInt('tasbeeh_total'), taps,
          reason: 'tasbeeh_total did not survive the process being killed');

      await tester.pumpWidget(const MaterialApp(home: TasbeehScreen()));
      await pumpFrames(tester);

      expect(find.text('$taps'), findsOneWidget,
          reason: 'the screen came up in a new process without the saved count');
      expect(find.text('المجموع: $taps'), findsOneWidget,
          reason: 'the running total did not come back in a new process');
    });
  }
}
