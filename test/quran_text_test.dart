import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeena/core/services/quran_repository.dart';

/// Guards the text that ships in assets/quran/quran_uthmani.json.
///
/// The text is the King Fahd Glorious Quran Printing Complex Hafs edition. A
/// mushaf missing one ayah is worse than no mushaf, so these are hard checks,
/// not smoke tests: if the file is ever regenerated and anything shifts, this
/// fails and the build should not ship.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Ayat per surah in the Hafs reading, 114 entries, 6236 in total.
  const hafsCounts = <int>[
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
    111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30,
    73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29,
    18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18,
    12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42,
    29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19,
    5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4,
    5, 6
  ];

  late Map<String, dynamic> doc;
  late List<dynamic> surahs;

  setUpAll(() async {
    final raw = await rootBundle.loadString(QuranRepository.assetPath);
    doc = jsonDecode(raw) as Map<String, dynamic>;
    surahs = doc['surahs'] as List;
  });

  test('the file is the KFGQPC Hafs edition, with its source recorded', () {
    expect(doc['source_url'], 'https://qurancomplex.gov.sa/fonts/hafs');
    expect(doc['source_zip_sha256'],
        'db6329e457b912e012160ec1eaa5cf15bd2116f47ea0f466a6c8951ea5f95c29');
    expect(doc['edition'].toString(), contains('KFGQPC'));
  });

  test('114 surahs, numbered 1 to 114 in order', () {
    expect(surahs.length, 114);
    for (var i = 0; i < surahs.length; i++) {
      expect(surahs[i]['n'], i + 1);
    }
    expect(doc['surah_count'], 114);
  });

  test('6236 ayat in total', () {
    var total = 0;
    for (final s in surahs) {
      total += (s['ayat'] as List).length;
    }
    expect(total, 6236);
    expect(doc['ayah_count'], 6236);
  });

  test('every surah has the ayah count of the Hafs reading', () {
    final actual = [for (final s in surahs) (s['ayat'] as List).length];
    expect(actual.length, hafsCounts.length);
    for (var i = 0; i < hafsCounts.length; i++) {
      expect(actual[i], hafsCounts[i], reason: 'surah ${i + 1}');
    }
  });

  test('no ayah is empty and none carries stray whitespace', () {
    for (final s in surahs) {
      for (final a in (s['ayat'] as List).cast<String>()) {
        expect(a.trim(), isNotEmpty, reason: 'surah ${s['n']}');
        expect(a, a.trim());
        expect(a.contains('  '), isFalse);
      }
    }
  });

  test('every surah has a name, and the names are distinct', () {
    final names = [for (final s in surahs) s['name'] as String];
    for (final n in names) {
      expect(n.trim(), isNotEmpty);
    }
    expect(names.toSet().length, 114);
    expect(names.first, 'الفاتحة');
    expect(names.last, 'الناس');
  });

  test('the text is Uthmani: no plain digits, no Latin letters', () {
    for (final s in surahs) {
      for (final a in (s['ayat'] as List).cast<String>()) {
        expect(RegExp(r'[0-9A-Za-z]').hasMatch(a), isFalse,
            reason: 'surah ${s['n']}');
      }
    }
  });

  test('ayat spot-checked character by character against the source', () {
    // Read straight out of the KFGQPC file, with tashkeel.
    expect(
      (surahs[0]['ayat'] as List)[0],
      '\u0628\u0650\u0633\u06e1\u0645\u0650 \u0671\u0644\u0644\u0651\u064e\u0647\u0650 \u0671\u0644\u0631\u0651\u064e\u062d\u06e1\u0645\u064e\u0670\u0646\u0650 \u0671\u0644\u0631\u0651\u064e\u062d\u0650\u064a\u0645\u0650',
    );
    expect((surahs[0]['ayat'] as List).length, 7);
    // Al-Ikhlas 1 and Al-Kahf 1, the same way.
    expect((surahs[111]['ayat'] as List)[0], startsWith('\u0642\u064f\u0644\u06e1 \u0647\u064f\u0648\u064e \u0671\u0644\u0644\u0651\u064e\u0647\u064f \u0623\u064e\u062d\u064e\u062f\u064c'));
    expect((surahs[17]['ayat'] as List)[0], startsWith('\u0671\u0644\u06e1\u062d\u064e\u0645\u06e1\u062f\u064f \u0644\u0650\u0644\u0651\u064e\u0647\u0650 \u0671\u0644\u0651\u064e\u0630\u0650\u064a\u0653 \u0623\u064e\u0646\u0632\u064e\u0644\u064e \u0639\u064e\u0644\u064e\u0649\u0670 \u0639\u064e\u0628\u06e1\u062f\u0650\u0647\u0650 \u0671\u0644\u06e1\u0643\u0650\u062a\u064e\u0670\u0628\u064e \u0648\u064e\u0644\u064e\u0645\u06e1 \u064a\u064e\u062c\u06e1\u0639\u064e\u0644 \u0644\u0651\u064e\u0647\u064f\u06e5 \u0639\u0650\u0648\u064e\u062c\u064e\u0627\u06dc'));
    // The basmala is recorded once and reused, not stored per surah.
    expect(doc['basmala'], isNotEmpty);
  });

  test('the repository loads the same text it ships', () async {
    await QuranRepository.instance.load();
    expect(QuranRepository.instance.surahCount, 114);
    expect(QuranRepository.instance.ayahCount, 6236);
    expect(QuranRepository.instance.surah(1).name, 'الفاتحة');
    expect(QuranRepository.instance.ayatOf(2).length, 286);
    expect(QuranRepository.instance.showsBasmala(1), isFalse);
    expect(QuranRepository.instance.showsBasmala(9), isFalse);
    expect(QuranRepository.instance.showsBasmala(2), isTrue);
  });
}
