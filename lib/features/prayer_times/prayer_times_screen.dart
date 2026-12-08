import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/services/prayer_time_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/services/hijri_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializePrayerTimes();
  }

  Future<void> _initializePrayerTimes() async {
    final service = PrayerTimeService.instance;
    try {
      if (service.prayerTimes == null) {
        // initialize() bounds its own location wait; this outer timeout is the
        // second belt: the screen must never sit on a spinner.
        await service.initialize().timeout(const Duration(seconds: 15));
      }
    } catch (_) {
      // No fix, no exception that matters: fall through to the fallback city.
    }
    if (service.prayerTimes == null) {
      service.applyFallbackCity();
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final prayerService = PrayerTimeService.instance;
    final hijriService = HijriService.instance;
    final timeFormat = DateFormat('hh:mm a', 'ar');
    final settings = context.watch<SettingsProvider>();
    final isRamadan = settings.isRamadanModeActive;

    // Build prayer list - add Taraweeh if Ramadan
    final prayerList = [
      {'key': 'fajr', 'time': prayerService.fajr, 'icon': Icons.wb_twilight, 'color': AppColors.fajr},
      {'key': 'sunrise', 'time': prayerService.sunrise, 'icon': Icons.wb_sunny, 'color': AppColors.sunrise},
      {'key': 'dhuhr', 'time': prayerService.dhuhr, 'icon': Icons.light_mode, 'color': AppColors.dhuhr},
      {'key': 'asr', 'time': prayerService.asr, 'icon': Icons.sunny_snowing, 'color': AppColors.asr},
      {'key': 'maghrib', 'time': prayerService.maghrib, 'icon': Icons.nights_stay, 'color': AppColors.maghrib},
      {'key': 'isha', 'time': prayerService.isha, 'icon': Icons.dark_mode, 'color': AppColors.isha},
    ];



    // Check if tonight is a special night for Tahajjud
    final isTahajjudNight = _isTahajjudNight(hijriService);

    // Add Taraweeh after Isha if Ramadan (Actual Date)
    if (hijriService.isRamadan && prayerService.isha != null) {
      prayerList.add({
        'key': 'taraweeh',
        'time': prayerService.isha!.add(const Duration(minutes: 30)),
        'icon': Icons.lightbulb,
        'color': AppColors.ramadanLantern,
      });
    }

    if (isTahajjudNight && prayerService.fajr != null) {
      prayerList.add({
        'key': 'tahajjud',
        'time': prayerService.fajr!.subtract(const Duration(hours: 2)),
        'icon': Icons.star,
        'color': const Color(0xFF311B92),
      });
    }

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('أوقات الصلاة')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('أوقات الصلاة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up),
            onPressed: () => _showMuezzinSelector(context, settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Location Card
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: Text(prayerService.locationName),
              subtitle: Text(
                prayerService.isUsingFallbackCity
                    ? 'لم نتمكن من تحديد موقعك، نعرض مواقيت ${AppConstants.fallbackCityName}. اضغط لإعادة المحاولة'
                    : 'اضغط لتحديث الموقع',
              ),
              trailing: const Icon(Icons.refresh),
              onTap: () async {
                // Bounded inside the service, and the list stays on screen:
                // refreshing never replaces the times with a spinner.
                await prayerService.updateLocation();
                if (mounted) setState(() {});
              },
            ),
          ).animate().fadeIn().slideX(),

          // Ramadan Info Card (Only show if actually Ramadan)
          if (hijriService.isRamadan) ...[
            const SizedBox(height: 12),
            Card(
              color: AppColors.ramadanLantern.withOpacity(0.2),
              child: ListTile(
                leading: const Text('🏮', style: TextStyle(fontSize: 24)),
                title: const Text('رمضان كريم'),
                subtitle: Text('اليوم ${hijriService.today.hDay} رمضان'),
              ),
            ).animate().fadeIn().shimmer(),
          ],

          const SizedBox(height: 16),

          // Prayer Times List
          ...prayerList.asMap().entries.map((entry) {
            final index = entry.key;
            final prayer = entry.value;
            final isNext = prayerService.nextPrayer == prayer['key'];
            final prayerKey = prayer['key'] as String;
            
            // Get Arabic name
            String prayerName;
            if (prayerKey == 'taraweeh') {
              prayerName = 'صلاة التراويح';
            } else if (prayerKey == 'tahajjud') {
              prayerName = 'صلاة التهجد';
            } else {
              prayerName = AppConstants.prayerNamesAr[prayerKey] ?? prayerKey;
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PrayerTimeRow(
                prayerName: prayerName,
                prayerTime: prayer['time'] as DateTime?,
                icon: prayer['icon'] as IconData,
                color: prayer['color'] as Color,
                isNext: isNext,
                timeFormat: timeFormat,
                onPlayPressed: () {
                  AudioService.instance.playAdhan(settings.selectedMuezzin);
                },
              ).animate(delay: Duration(milliseconds: 100 * index)).fadeIn().slideX(),
            );
          }),
        ],
      ),
    );
  }

  bool _isTahajjudNight(HijriService hijriService) {
    // Tahajjud only during last 10 nights of Ramadan
    final today = hijriService.today;
    
    // Only show Tahajjud in last 10 nights of Ramadan (nights 21-30)
    if (hijriService.isRamadan && today.hDay >= 21) {
      return true;
    }
    
    return false;
  }

  void _showMuezzinSelector(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'اختر المؤذن',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              ...AppConstants.defaultMuezzins.map((muezzin) {
                final isSelected = settings.selectedMuezzin == muezzin['id'];
                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected ? Theme.of(context).colorScheme.primary : null,
                  ),
                  title: Text(muezzin['name']!),
                  onTap: () {
                    settings.setSelectedMuezzin(muezzin['id']!);
                    Navigator.pop(context);
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _PrayerTimeRow extends StatelessWidget {
  final String prayerName;
  final DateTime? prayerTime;
  final IconData icon;
  final Color color;
  final bool isNext;
  final DateFormat timeFormat;
  final VoidCallback onPlayPressed;

  const _PrayerTimeRow({
    required this.prayerName,
    required this.prayerTime,
    required this.icon,
    required this.color,
    required this.isNext,
    required this.timeFormat,
    required this.onPlayPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isNext ? color : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: !isNext
            ? Border.all(color: color.withOpacity(0.3), width: 2)
            : null,
        boxShadow: isNext
            ? [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isNext ? Colors.white.withOpacity(0.2) : color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isNext ? Colors.white : color,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prayerName,
                  style: TextStyle(
                    color: isNext ? Colors.white : null,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isNext)
                  Text(
                    'الصلاة القادمة',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            prayerTime != null ? timeFormat.format(prayerTime!) : '--:--',
            style: TextStyle(
              color: isNext ? Colors.white : null,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.play_circle_outline,
              color: isNext ? Colors.white : color,
            ),
            onPressed: onPlayPressed,
          ),
        ],
      ),
    );
  }
}
