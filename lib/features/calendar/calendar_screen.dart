import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/services/prayer_time_service.dart';
import '../../core/services/hijri_service.dart';
import '../../core/theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  @override
  Widget build(BuildContext context) {
    final hijriService = HijriService.instance;
    final prayerService = PrayerTimeService.instance;
    final timeFormat = DateFormat('hh:mm a', 'ar');
    
    final isRamadan = hijriService.isRamadan;
    final ramadanDay = hijriService.ramadanDayNumber;
    final remainingDays = hijriService.remainingRamadanDays;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإمساكية'),
        backgroundColor: isRamadan ? AppColors.ramadanPrimary : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Ramadan Status Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isRamadan
                      ? [AppColors.ramadanPrimary, const Color(0xFF9C27B0)]
                      : [AppColors.primary, AppColors.primaryLight],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (isRamadan ? AppColors.ramadanPrimary : AppColors.primary)
                        .withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    isRamadan ? Icons.nightlight_round : Icons.calendar_today,
                    size: 48,
                    color: isRamadan ? AppColors.ramadanSecondary : Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isRamadan ? 'رمضان كريم 🌙' : 'ليس رمضان حالياً',
                    style: TextStyle(
                      color: isRamadan ? AppColors.ramadanSecondary : Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (isRamadan) ...[
                    Text(
                      'اليوم $ramadanDay من رمضان',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'متبقي $remainingDays يوم',
                      style: TextStyle(color: Colors.white.withOpacity(0.8)),
                    ),
                  ] else ...[
                    Text(
                      'متبقي ${hijriService.daysUntilRamadan} يوم على رمضان',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ],
              ),
            ).animate().fadeIn().scale(),

            const SizedBox(height: 24),

            // Today's Imsakiya - Only visible during Ramadan
            if (isRamadan)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.today,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'إمساكية اليوم',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hijriService.hijriDateFormatted,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      hijriService.gregorianDateFormatted,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Imsak Time
                    _buildTimeRow(
                      context,
                      icon: Icons.restaurant,
                      title: 'الإمساك',
                      time: prayerService.fajr != null
                          ? timeFormat.format(
                              prayerService.fajr!.subtract(const Duration(minutes: 10)))
                          : '--:--',
                      color: AppColors.fajr,
                    ),
                    const SizedBox(height: 12),

                    // Fajr Time
                    _buildTimeRow(
                      context,
                      icon: Icons.wb_twilight,
                      title: 'الفجر',
                      time: prayerService.fajr != null
                          ? timeFormat.format(prayerService.fajr!)
                          : '--:--',
                      color: AppColors.fajr,
                    ),
                    const SizedBox(height: 12),

                    // Sunrise
                    _buildTimeRow(
                      context,
                      icon: Icons.wb_sunny,
                      title: 'الشروق',
                      time: prayerService.sunrise != null
                          ? timeFormat.format(prayerService.sunrise!)
                          : '--:--',
                      color: AppColors.sunrise,
                    ),
                    const SizedBox(height: 12),

                    // Maghrib (Iftar)
                    _buildTimeRow(
                      context,
                      icon: Icons.nights_stay,
                      title: 'الإفطار (المغرب)',
                      time: prayerService.maghrib != null
                          ? timeFormat.format(prayerService.maghrib!)
                          : '--:--',
                      color: AppColors.maghrib,
                      highlight: isRamadan,
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

            const SizedBox(height: 16),

            // Fasting Hours - Only visible during Ramadan
            if (isRamadan && prayerService.fajr != null && prayerService.maghrib != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.timer,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ساعات الصيام',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              _calculateFastingHours(prayerService),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),

            const SizedBox(height: 24),

            // Ramadan Tips
            if (isRamadan) ...[
              Card(
                color: AppColors.ramadanPrimary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb,
                            color: AppColors.ramadanSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'نصيحة اليوم',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _getRamadanTip(ramadanDay),
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 400.ms),
            ],

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String time,
    required Color color,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? color.withOpacity(0.15) : null,
        borderRadius: BorderRadius.circular(12),
        border: highlight ? Border.all(color: color, width: 2) : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const Spacer(),
          Text(
            time,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: highlight ? color : null,
            ),
          ),
        ],
      ),
    );
  }

  String _calculateFastingHours(PrayerTimeService prayerService) {
    if (prayerService.fajr == null || prayerService.maghrib == null) {
      return '--:--';
    }
    
    final duration = prayerService.maghrib!.difference(prayerService.fajr!);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    
    return '$hours ساعة و $minutes دقيقة';
  }

  String _getRamadanTip(int day) {
    final tips = [
      'أكثر من الاستغفار في هذا الشهر المبارك',
      'لا تنسَ صلاة التراويح',
      'تصدق ولو بالقليل فالأجر مضاعف',
      'اقرأ جزءاً من القرآن يومياً',
      'أحسن إلى جيرانك وأهلك',
      'صلِّ الضحى وقيام الليل',
      'أكثر من الدعاء خاصة قبل الإفطار',
      'تسحّر فإن في السحور بركة',
      'لا تسرف في الطعام عند الإفطار',
      'استغل العشر الأواخر بالدعاء والعبادة',
    ];
    
    return tips[(day - 1) % tips.length];
  }
}
