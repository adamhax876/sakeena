import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeena/features/quran_khatm/quran_khatm_screen.dart';

Widget _host() {
  return const MaterialApp(
    locale: Locale('ar', 'EG'),
    supportedLocales: [Locale('ar', 'EG'), Locale('en', 'US')],
    localizationsDelegates: [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: QuranKhatmScreen(),
  );
}

String arabicNum(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

Finder juzCell(String number) => find.descendant(
      of: find.byType(GridView),
      matching: find.text(number),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('ar', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('an unstarted khatm offers a plan and no tickable juz',
      (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(find.text('ابدأ ختمة جديدة'), findsOneWidget);
    expect(find.text('ابدأ الختمة'), findsOneWidget);
    // Nothing to tick before the khatm is started.
    expect(find.text('١'), findsNothing);
  });

  testWidgets('starting a khatm shows the plan and saves it', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    await tester.tap(find.text('ابدأ الختمة'));
    await tester.pumpAndSettle();

    expect(find.text('٠ / ٣٠ جزء'), findsOneWidget);
    expect(find.textContaining('اليوم ١ من ٣٠'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('quran_khatm_start_date'), isNotNull);
    expect(prefs.getInt('quran_khatm_target_days'), 30);
  });

  testWidgets('ticking a juz updates progress and persists', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ الختمة'));
    await tester.pumpAndSettle();

    await tester.tap(juzCell('١'));
    await tester.pumpAndSettle();

    expect(find.text('١ / ٣٠ جزء'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('quran_khatm_completed')!;
    expect(saved.split(',')[0], '1');
    expect(saved.split(',').where((e) => e == '1').length, 1);

    // Reopen the screen: the tick must still be there.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(find.text('١ / ٣٠ جزء'), findsOneWidget);
  });

  testWidgets('finishing all 30 juz shows the completion dialog',
      (tester) async {
    // Tall surface so every juz cell is on screen and can be tapped.
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ الختمة'));
    await tester.pumpAndSettle();

    for (var juz = 1; juz <= 30; juz++) {
      await tester.tap(juzCell(arabicNum(juz)));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('ختمة مكتملة 🎉'), findsOneWidget);
    expect(find.text('٣٠ / ٣٠ جزء'), findsOneWidget);
  });

  testWidgets('target days can be changed after the khatm has started',
      (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ الختمة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تعديل المدة'));
    await tester.pumpAndSettle();
    expect(find.text('مدة الختمة'), findsOneWidget);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.textContaining('اليوم ١ من ٣٠'), findsOneWidget);
  });

  testWidgets('reset clears the ticks but keeps the khatm running',
      (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ الختمة'));
    await tester.pumpAndSettle();
    await tester.tap(juzCell('١'));
    await tester.pumpAndSettle();
    expect(find.text('١ / ٣٠ جزء'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعادة تعيين التقدم').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعادة التعيين'));
    await tester.pumpAndSettle();

    expect(find.text('٠ / ٣٠ جزء'), findsOneWidget);
    // Still in the running khatm, not back at the start card.
    expect(find.text('ابدأ ختمة جديدة'), findsNothing);
  });
}
