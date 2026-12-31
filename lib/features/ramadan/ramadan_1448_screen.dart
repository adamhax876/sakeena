import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/hijri_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_digits.dart';

/// Ramadan 1448 (2027) guide: the month's dates, the moon-sighting adjustment,
/// the last ten nights and Laylat al-Qadr, and the Eid takbeer.
///
/// The dates here are astronomical projections. Egypt's Dar al-Ifta announces
/// the real start after watching the crescent on the evening of 7 February 2027,
/// so every night is shown for both possible starts (8 or 9 February).
class Ramadan1448Screen extends StatelessWidget {
  const Ramadan1448Screen({super.key});

  // Astronomical projections for Ramadan 1448 / 2027 (Egypt).
  static final DateTime _startMonday = DateTime(2027, 2, 8);
  static final DateTime _startTuesday = DateTime(2027, 2, 9);

  static const List<String> _weekdaysAr = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String _formatDate(DateTime date) {
    final weekday = _weekdaysAr[date.weekday - 1];
    final month = _monthsAr[date.month - 1];
    return '$weekday ${arabicDigits(date.day)} $month ${arabicDigits(date.year)}';
  }

  /// The night that opens a Ramadan day: it begins at Maghrib the evening before.
  static DateTime _nightBefore(DateTime start, int ramadanDay) {
    return start.add(Duration(days: ramadanDay - 2));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final hijri = HijriService.instance;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('رمضان ١٤٤٨'),
        backgroundColor: AppColors.ramadanPrimary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _headerCard(context),
            const SizedBox(height: 16),
            _datesCard(context, theme),
            const SizedBox(height: 16),
            _adjustCard(context, theme, settings, hijri),
            const SizedBox(height: 16),
            _lastTenNightsCard(context, theme),
            const SizedBox(height: 16),
            _qadrDuaCard(context, theme),
            const SizedBox(height: 16),
            _eidCard(context, theme),
            const SizedBox(height: 16),
            _footerNote(theme),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _headerCard(BuildContext context) {
    final hijri = HijriService.instance;
    final isRamadan = hijri.isRamadan;
    final ramadanDay = hijri.ramadanDayNumber;

    final String status;
    if (isRamadan) {
      status = ramadanDay >= 21
          ? 'اليوم ${arabicDigits(ramadanDay)} من رمضان — أنت في العشر الأواخر'
          : 'اليوم ${arabicDigits(ramadanDay)} من رمضان';
    } else if (hijri.today.hMonth == 8) {
      status = 'باقي ${arabicDigits(hijri.daysUntilRamadan)} يوم على رمضان';
    } else {
      status = 'رمضان ١٤٤٨ يبدأ في فبراير ٢٠٢٧';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.ramadanPrimary, Color(0xFF311B92)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.nightlight_round,
                  color: AppColors.ramadanSecondary, size: 28),
              const SizedBox(width: 8),
              Text(
                'رمضان ١٤٤٨ — ٢٠٢٧',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            status,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _datesCard(BuildContext context, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مواعيد الشهر', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 12),
            _dateRow(
              theme,
              icon: Icons.visibility,
              title: 'استطلاع هلال رمضان',
              value: 'مساء ${_formatDate(DateTime(2027, 2, 7))}',
            ),
            _dateRow(
              theme,
              icon: Icons.nightlight_round,
              title: 'أول أيام رمضان (فلكيًا)',
              value: _formatDate(_startMonday),
            ),
            _dateRow(
              theme,
              icon: Icons.event_repeat,
              title: 'لو لم يُرَ الهلال',
              value: _formatDate(_startTuesday),
            ),
            _dateRow(
              theme,
              icon: Icons.star,
              title: 'ليلة القدر (الليلة الأرجح: ٢٧)',
              value: 'تبدأ مغرب ${_formatDate(_nightBefore(_startMonday, 27))}',
            ),
            _dateRow(
              theme,
              icon: Icons.celebration,
              title: 'عيد الفطر (فلكيًا)',
              value: '${_formatDate(DateTime(2027, 3, 10))} أو ${_formatDate(DateTime(2027, 3, 9))}',
            ),
            const SizedBox(height: 8),
            Text(
              'المواعيد فلكية. دار الإفتاء المصرية تعلن البداية الرسمية بعد رؤية الهلال، '
              'فقد يبدأ الشهر يومًا قبل التاريخ المتوقع أو بعده.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateRow(ThemeData theme, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.ramadanPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _adjustCard(BuildContext context, ThemeData theme,
      SettingsProvider settings, HijriService hijri) {
    final adjust = settings.hijriAdjust;
    final hijriToday = hijri.today;
    final hijriText =
        '${arabicDigits(hijriToday.hDay)} ${(AppConstants.hijriMonthsAr[hijriToday.hMonth - 1])} ${arabicDigits(hijriToday.hYear)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('اضبط بداية الشهر', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'لو أعلنت دار الإفتاء أن رمضان بدأ يومًا مختلفًا عن حساب التطبيق، '
              'اضبط الفرق هنا فيتغيّر التاريخ الهجري وإمساكية الشهر معه.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: adjust > -2
                      ? () => settings.setHijriAdjust(adjust - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  tooltip: 'يوم قبل',
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        hijriText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        adjust == 0
                            ? 'بدون تعديل'
                            : '${arabicDigits(adjust.abs())} يوم ${adjust > 0 ? 'بعد' : 'قبل'} الحساب',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: adjust < 2
                      ? () => settings.setHijriAdjust(adjust + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'يوم بعد',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _lastTenNightsCard(BuildContext context, ThemeData theme) {
    const oddNights = [21, 23, 25, 27, 29];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('العشر الأواخر', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'كان النبي ﷺ يجتهد في العشر الأواخر ما لا يجتهد في غيرها، '
              'ويلتمس ليلة القدر في الليالي الوترية. هذه مواعيدها لو بدأ رمضان يوم ${_formatDate(_startMonday)}:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ...oddNights.map((night) {
              final isQadr = night == 27;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isQadr
                      ? AppColors.ramadanSecondary.withOpacity(0.18)
                      : theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isQadr
                        ? AppColors.ramadanSecondary
                        : theme.dividerColor.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isQadr ? Icons.auto_awesome : Icons.dark_mode_outlined,
                      size: 18,
                      color: isQadr
                          ? AppColors.ramadanAccent
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'ليلة ${arabicDigits(night)} — تبدأ مغرب ${_formatDate(_nightBefore(_startMonday, night))}',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 4),
            Text(
              'لو أعلنت الإفتاء أن رمضان يبدأ يوم ${_formatDate(_startTuesday)}، '
              'تتأخر كل ليلة يومًا واحدًا (ليلة ٢٧ تبدأ مغرب ${_formatDate(_nightBefore(_startTuesday, 27))}).',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _qadrDuaCard(BuildContext context, ThemeData theme) {
    const dua = 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('دعاء ليلة القدر', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.ramadanPrimary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                dua,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 20,
                  height: 1.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(const ClipboardData(text: dua));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ الدعاء')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('نسخ'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eidCard(BuildContext context, ThemeData theme) {
    const takbeer = 'الله أكبر الله أكبر، لا إله إلا الله، والله أكبر الله أكبر، ولله الحمد';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('العيد', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('تكبيرات العيد', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              takbeer,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 18,
                height: 1.8,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'في أول أيام العيد يعرض التطبيق موعد صلاة العيد ويهنئك، '
              'فاحرص على صلاة العيد مع الجماعة.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _footerNote(ThemeData theme) {
    return Text(
      'التطبيق بلا إعلانات، ولا يجمع بياناتك. المواعيد الفلكية من حسابات المعهد القومي '
      'للبحوث الفلكية والجيوفيزيقية، والتوقيت الرسمي من دار الإفتاء المصرية.',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium,
    );
  }
}
