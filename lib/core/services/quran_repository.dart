import 'dart:convert';

import 'package:flutter/services.dart';

/// One surah's entry in the index.
class SurahInfo {
  final int number;

  /// The name without diacritics, for lists and search: "الفاتحة", "البقرة".
  final String name;

  /// The name as the mushaf prints it, diacritics included: "سُورَةُ الفَاتِحَةِ".
  final String nameVocalized;

  final int ayahCount;

  const SurahInfo({
    required this.number,
    required this.name,
    required this.nameVocalized,
    required this.ayahCount,
  });
}

/// The Quran text that ships inside the app.
///
/// The text is the King Fahd Glorious Quran Printing Complex (KFGQPC) Hafs
/// edition, version 3.0 - the machine-readable text the Complex publishes with
/// its Hafs Uthmani font, matching the Madinah Mushaf, narration of Hafs 'an
/// 'Asim. [assetPath] is generated from that file and carries the source URL
/// and the SHA-256 of the package it came from in its own header.
///
/// Nothing here edits the text. If it is ever regenerated, the checks in
/// test/quran_text_test.dart must still pass: 114 surahs, 6236 ayat, and the
/// per-surah counts of the Hafs reading.
class QuranRepository {
  QuranRepository._();

  static final QuranRepository instance = QuranRepository._();

  static const String assetPath = 'assets/quran/quran_uthmani.json';

  /// The font the text is laid out in. Declared in pubspec.yaml.
  static const String fontFamily = 'KFGQPC Hafs';

  List<SurahInfo> _surahs = const [];
  List<List<String>> _ayat = const [];
  String _basmala = '';
  String _edition = '';
  String _sourceUrl = '';
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<SurahInfo> get surahs => _surahs;
  String get basmala => _basmala;
  String get edition => _edition;
  String get sourceUrl => _sourceUrl;
  int get surahCount => _surahs.length;
  int get ayahCount => _ayat.fold<int>(0, (sum, list) => sum + list.length);

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString(assetPath);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final list = (map['surahs'] as List).cast<Map<String, dynamic>>();
    _ayat = [
      for (final s in list) (s['ayat'] as List).cast<String>(),
    ];
    _surahs = [
      for (final s in list)
        SurahInfo(
          number: s['n'] as int,
          name: s['name'] as String,
          nameVocalized: s['nameVocalized'] as String,
          ayahCount: (s['ayat'] as List).length,
        ),
    ];
    _basmala = map['basmala'] as String? ?? '';
    _edition = map['edition'] as String? ?? '';
    _sourceUrl = map['source_url'] as String? ?? '';
    _loaded = true;
  }

  SurahInfo surah(int number) => _surahs[number - 1];

  List<String> ayatOf(int surahNumber) => _ayat[surahNumber - 1];

  String ayah(int surahNumber, int ayahNumber) =>
      _ayat[surahNumber - 1][ayahNumber - 1];

  /// Al-Fatiha's basmala is ayah 1, and At-Tawbah has none. Every other surah
  /// opens with it, outside the numbered ayat.
  bool showsBasmala(int surahNumber) => surahNumber != 1 && surahNumber != 9;
}
