import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/quran_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_digits.dart';

/// The mushaf: a list of the 114 surahs, and a reader for each of them.
///
/// The text comes from [QuranRepository] and is never assembled, trimmed or
/// reordered here - the reader only lays out what the file holds, so what the
/// user reads is what the King Fahd Complex published.
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  static const String _keyLastSurah = 'quran_last_surah';

  bool _loading = true;
  String? _error;
  int? _lastSurah;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await QuranRepository.instance.load();
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _lastSurah = prefs.getInt(_keyLastSurah);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _open(int surahNumber) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(surahNumber: surahNumber),
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _lastSurah = prefs.getInt(_keyLastSurah));
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصحف'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('تعذر تحميل نص المصحف\n$_error',
                        textAlign: TextAlign.center),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  itemCount: repo.surahCount + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) return _header(repo);
                    final surah = repo.surah(index);
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      color: Theme.of(context).cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: AppColors.primary.withOpacity(0.08),
                        ),
                      ),
                      child: ListTile(
                        onTap: () => _open(surah.number),
                        leading: _SurahNumber(number: surah.number),
                        title: Text(
                          surah.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${arabicDigits(surah.ayahCount)} آية',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_left, size: 20),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _header(QuranRepository repo) {
    final last = _lastSurah;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Column(
            children: [
              const Text(
                'المصحف الشريف',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'مصحف المدينة النبوية · رواية حفص عن عاصم · الرسم العثماني',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${arabicDigits(repo.surahCount)} سورة · ${arabicDigits(repo.ayahCount)} آية',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        if (last != null && last >= 1 && last <= repo.surahCount)
          Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 10),
            color: AppColors.secondary.withOpacity(0.12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              onTap: () => _open(last),
              leading: const Icon(Icons.bookmark_outline,
                  color: AppColors.secondaryDark),
              title: Text('متابعة القراءة: ${repo.surah(last).name}'),
              trailing: const Icon(Icons.chevron_left, size: 20),
            ),
          ),
      ],
    );
  }
}

class _SurahNumber extends StatelessWidget {
  final int number;

  const _SurahNumber({required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withOpacity(0.08),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: Text(
        arabicDigits(number),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

/// Reads one surah: the whole text of the surah in one flow, ayah numbers
/// inside it, in the KFGQPC Hafs font the text was set in.
class SurahReaderScreen extends StatefulWidget {
  final int surahNumber;

  const SurahReaderScreen({super.key, required this.surahNumber});

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  static const String _keyLastSurah = 'quran_last_surah';
  static const String _keyFontSize = 'quran_font_size';
  static const double _minFont = 18;
  static const double _maxFont = 44;

  double _fontSize = 26;
  late int _surahNumber;
  bool _loading = true;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.surahNumber;
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await QuranRepository.instance.load();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _fontSize = (prefs.getDouble(_keyFontSize) ?? 26).clamp(_minFont, _maxFont);
      _loading = false;
    });
    await _remember();
  }

  Future<void> _remember() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastSurah, _surahNumber);
  }

  Future<void> _setFont(double size) async {
    final clamped = size.clamp(_minFont, _maxFont);
    setState(() => _fontSize = clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyFontSize, clamped);
  }

  void _goTo(int surahNumber) {
    setState(() => _surahNumber = surahNumber);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _remember();
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('المصحف')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final surah = repo.surah(_surahNumber);
    final ayat = repo.ayatOf(_surahNumber);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(surah.name),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _surahHeader(surah),
                  if (repo.showsBasmala(_surahNumber)) _basmala(),
                  _mushafText(ayat),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      '${surah.name} · ${arabicDigits(surah.ayahCount)} آية',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _bottomBar(surah),
        ],
      ),
    );
  }

  Widget _surahHeader(SurahInfo surah) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withOpacity(0.5)),
        color: AppColors.secondary.withOpacity(0.07),
      ),
      child: Text(
        surah.nameVocalized,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: const TextStyle(
          fontFamily: QuranRepository.fontFamily,
          fontSize: 22,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  Widget _basmala() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        QuranRepository.instance.basmala,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: QuranRepository.fontFamily,
          fontSize: _fontSize * 0.95,
          height: 2.0,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  /// The surah in one continuous flow, ayah by ayah, the way a page of the
  /// mushaf reads. The ayah number sits inside the ayah marker (U+06DD) that
  /// the KFGQPC text uses.
  Widget _mushafText(List<String> ayat) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < ayat.length; i++) {
      spans.add(TextSpan(text: '${ayat[i]} '));
      spans.add(
        TextSpan(
          text: '\u06DD${arabicDigits(i + 1)} ',
          style: TextStyle(
            color: AppColors.secondaryDark,
            fontSize: _fontSize * 0.78,
          ),
        ),
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RichText(
        textAlign: TextAlign.justify,
        text: TextSpan(
          style: TextStyle(
            fontFamily: QuranRepository.fontFamily,
            fontSize: _fontSize,
            height: 2.1,
            color: AppColors.textPrimary,
          ),
          children: spans,
        ),
      ),
    );
  }

  Widget _bottomBar(SurahInfo surah) {
    final hasPrev = _surahNumber > 1;
    final hasNext = _surahNumber < QuranRepository.instance.surahCount;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'السورة السابقة',
              onPressed: hasPrev ? () => _goTo(_surahNumber - 1) : null,
              icon: const Icon(Icons.arrow_back),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'تصغير الخط',
                  onPressed: _fontSize > _minFont
                      ? () => _setFont(_fontSize - 2)
                      : null,
                  icon: const Icon(Icons.text_decrease),
                ),
                IconButton(
                  tooltip: 'تكبير الخط',
                  onPressed: _fontSize < _maxFont
                      ? () => _setFont(_fontSize + 2)
                      : null,
                  icon: const Icon(Icons.text_increase),
                ),
              ],
            ),
            IconButton(
              tooltip: 'السورة التالية',
              onPressed: hasNext ? () => _goTo(_surahNumber + 1) : null,
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ),
    );
  }
}
