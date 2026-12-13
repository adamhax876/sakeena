import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeena/core/services/settings_provider.dart';
import 'package:sakeena/widgets/khatm_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('settings provider loads its defaults', () async {
    final provider = SettingsProvider();
    await provider.initialize();
    expect(provider.isInitialized, isTrue);
    expect(provider.selectedMuezzin, isNotEmpty);
  });

  testWidgets('khatm card invites the user to start a khatm', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: KhatmCard()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ختمة القرآن'), findsOneWidget);
    expect(find.textContaining('لم تبدأ ختمة بعد'), findsOneWidget);
  });

  testWidgets('khatm card shows saved progress', (tester) async {
    final completed = List<String>.filled(30, '0');
    completed[0] = '1';
    completed[1] = '1';
    completed[2] = '1';
    SharedPreferences.setMockInitialValues({
      'quran_khatm_completed': completed.join(','),
      'quran_khatm_start_date': DateTime.now().toIso8601String(),
      'quran_khatm_target_days': 30,
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: KhatmCard()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('٣ من ٣٠ جزء'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
