import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/services/prayer_time_service.dart';
import '../../core/services/hijri_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/services/audio_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_decorations.dart';
import '../../widgets/prayer_card.dart';
import '../../widgets/date_header.dart';
import '../../widgets/next_prayer_card.dart';
import '../../widgets/khatm_card.dart';
import '../../widgets/ramadan_guide_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
  }

  Future<void> _loadPrayerTimes() async {
    try {
      final prayerService = PrayerTimeService.instance;
      // If already initialized, don't wait
      if (prayerService.prayerTimes != null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        return;
      }
      
      // Add timeout to prevent forever loading
      await prayerService.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('Prayer times loading timed out');
        },
      );
    } catch (e) {
      debugPrint('Error loading prayer times: $e');
    }
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayerService = PrayerTimeService.instance;
    final hijriService = HijriService.instance;
    final isRamadan = settings.isRamadanModeActive;  // Theme-based (for decorations)
    final actualRamadan = hijriService.isRamadan;  // True Hijri calendar check (for Imsakiya)

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await prayerService.updateLocation();
            setState(() {});
          },
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 220,
                floating: false,
                pinned: true,
                centerTitle: true,
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: true,
                  title: Text(
                    AppConstants.appName,
                    style: TextStyle(
                      color: AppTheme.getHeaderTitleColor(settings.selectedTheme),
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: isRamadan ? null : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppTheme.getHeaderGradient(settings.selectedTheme),
                      ),
                      image: isRamadan
                          ? DecorationImage(
                              image: const AssetImage('assets/images/ramadan_bg.png'),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                Colors.black.withOpacity(0.2), 
                                BlendMode.darken,
                              ),
                            )
                          : null,
                    ),
                    child: Stack(
                      children: [
                        // Theme-specific decorations
                        Positioned.fill(
                          child: ThemeDecorations.getHeaderDecoration(
                            settings.selectedTheme,
                            height: 220,
                          ),
                        ),

                        // Ramadan Lantern Decoration
                        if (isRamadan)
                          Positioned(
                            top: -20,
                            right: 10,
                            child: Opacity(
                              opacity: 0.9,
                              child: Image.asset(
                                'assets/images/ramadan_lantern.png',
                                width: 220, 
                                fit: BoxFit.contain,
                              ).animate(onPlay: (c) => c.repeat(reverse: true))
                               .moveY(begin: 0, end: 10, duration: 2.seconds, curve: Curves.easeInOut),
                            ),
                          ),

                        // Center icon (Only if not Ramadan or if desired)
                        if (!isRamadan)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 40),
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.1),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 2,
                                  ),
                                ),
                                child: const Text(
                                  '🕌',
                                  style: TextStyle(fontSize: 48),
                                ).animate().fadeIn().scale(),
                              ),
                            ),
                          ),
                        
                        // Additional simple sparkles for Ramadan
                        if (isRamadan) ...[
                          Positioned(
                            top: 60,
                            left: 30,
                            child: const Icon(Icons.star, color: Colors.amber, size: 16)
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .fadeIn(duration: 1.seconds)
                                .scale(begin: const Offset(0.5, 0.5)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Header
                      DateHeader(
                        hijriDate: hijriService.hijriDateFormatted,
                        gregorianDate: hijriService.gregorianDateFormatted,
                        dayName: hijriService.dayName,
                      ).animate().fadeIn(delay: 100.ms).slideX(),

                      const SizedBox(height: 24),

                      // Ramadan Banner (Only show if actually Ramadan)
                      if (hijriService.isRamadan) ...[
                        _buildRamadanBanner(hijriService),
                        const SizedBox(height: 24),
                      ],

                      // Next Prayer Card
                      NextPrayerCard(
                        prayerName: prayerService.nextPrayer != null
                            ? AppConstants.prayerNamesAr[prayerService.nextPrayer] ?? ''
                            : '',
                        prayerTime: prayerService.nextPrayerTime,
                        timeRemaining: prayerService.timeUntilNextPrayer,
                      ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),

                      const SizedBox(height: 16),

                      // Quran khatm planner entry point
                      const KhatmCard().animate().fadeIn(delay: 250.ms),

                      const SizedBox(height: 12),

                      // Ramadan 1448 guide (dates, Laylat al-Qadr, Eid)
                      const RamadanGuideCard().animate().fadeIn(delay: 260.ms),

                      const SizedBox(height: 8),

                      // Location
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            prayerService.locationName,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () async {
                              await prayerService.updateLocation();
                              setState(() {});
                            },
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('تحديث'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Prayer Times Grid
                      Text(
                        'أوقات الصلاة',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),

                      _buildPrayerTimesGrid(prayerService),

                      // Imsakiya Table - Only visible during actual Ramadan month (Hijri calendar)
                      if (actualRamadan) ...[
                        const SizedBox(height: 24),
                        _buildImsakiyaTable(context, prayerService, hijriService),
                      ],
                      
                      // Eid Prayer Time - Show after Ramadan ends (Shawwal 1-3)
                      if (hijriService.isEidAlFitr || (hijriService.today.hMonth == 10 && hijriService.today.hDay <= 3)) ...[
                        const SizedBox(height: 24),
                        _buildEidPrayerCard(context),
                      ],

                      const SizedBox(height: 24),

                      // Quick Actions
                      Text(
                        'إجراءات سريعة',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),

                      _buildQuickActions(context),

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRamadanBanner(HijriService hijriService) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6A1B9A),
            Color(0xFF9C27B0),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.ramadanPrimary.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.nightlight_round,
            color: AppColors.ramadanSecondary,
            size: 40,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رمضان كريم 🌙',
                  style: TextStyle(
                    color: AppColors.ramadanSecondary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اليوم ${hijriService.ramadanDayNumber} من رمضان',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().shimmer(
          duration: 2.seconds,
          color: AppColors.ramadanSecondary.withOpacity(0.3),
        );
  }

  /// Imsakiya Table - Shows Suhoor (30 min before Fajr) and Iftar (Maghrib) times during Ramadan
  Widget _buildImsakiyaTable(BuildContext context, PrayerTimeService prayerService, HijriService hijriService) {
    final fajrTime = prayerService.fajr;
    final maghribTime = prayerService.maghrib;
    
    // Suhoor is 30 minutes before Fajr
    final suhoorTime = fajrTime?.subtract(const Duration(minutes: 30));
    
    // Format time in 12-hour format with Arabic AM/PM
    String formatTime12hr(DateTime? time) {
      if (time == null) return '--:--';
      final hour = time.hour;
      final minute = time.minute.toString().padLeft(2, '0');
      final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
      final ampm = hour < 12 ? 'ص' : 'م';
      return '$hour12:$minute $ampm';
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF311B92)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🌙', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              const Text(
                'إمساكية رمضان',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildImsakiyaItem(
                  icon: Icons.nightlight_round,
                  title: 'السحور',
                  time: formatTime12hr(suhoorTime),
                  color: const Color(0xFF4DD0E1),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildImsakiyaItem(
                  icon: Icons.wb_sunny,
                  title: 'الإفطار',
                  time: formatTime12hr(maghribTime),
                  color: const Color(0xFFFFB74D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'اليوم ${hijriService.ramadanDayNumber} من رمضان',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.2);
  }

  Widget _buildImsakiyaItem({required IconData icon, required String title, required String time, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          Text(time, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// Eid Prayer Card - Shows Eid prayer time (visible during Shawwal 1-3)
  Widget _buildEidPrayerCard(BuildContext context) {
    final sunriseTime = PrayerTimeService.instance.sunrise;
    final eidPrayerTime = sunriseTime?.add(const Duration(minutes: 30));
    
    String formatTime(DateTime? time) {
      if (time == null) return '--:--';
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00C853), Color(0xFF00E676)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'عيد مبارك!',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text('موعد صلاة العيد', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              formatTime(eidPrayerTime),
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().shimmer(duration: 2.seconds, color: Colors.white.withOpacity(0.3));
  }

  Widget _buildPrayerTimesGrid(PrayerTimeService prayerService) {
    final prayers = [
      {'key': 'fajr', 'time': prayerService.fajr, 'color': AppColors.fajr},
      {'key': 'sunrise', 'time': prayerService.sunrise, 'color': AppColors.sunrise},
      {'key': 'dhuhr', 'time': prayerService.dhuhr, 'color': AppColors.dhuhr},
      {'key': 'asr', 'time': prayerService.asr, 'color': AppColors.asr},
      {'key': 'maghrib', 'time': prayerService.maghrib, 'color': AppColors.maghrib},
      {'key': 'isha', 'time': prayerService.isha, 'color': AppColors.isha},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: prayers.length,
      itemBuilder: (context, index) {
        final prayer = prayers[index];
        return PrayerCard(
          prayerName: AppConstants.prayerNamesAr[prayer['key'] as String] ?? '',
          prayerTime: prayer['time'] as DateTime?,
          color: prayer['color'] as Color,
          isNext: prayerService.nextPrayer == prayer['key'],
        ).animate(delay: Duration(milliseconds: 100 * index)).fadeIn().scale();
      },
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: _QuickActionButton(
            icon: Icons.auto_stories_outlined,
            label: 'المصحف',
            onTap: () {
              Navigator.pushNamed(context, '/quran');
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.menu_book,
                label: 'الأذكار',
                onTap: () {
                  Navigator.pushNamed(context, '/azkar');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.calendar_month,
                label: 'الإمساكية',
                onTap: () {
                  Navigator.pushNamed(context, '/calendar');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.play_circle,
                label: 'استمع',
                onTap: () {
                  _playAdhan(context);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.auto_stories,
                label: 'أذكار الصلاة',
                onTap: () {
                  Navigator.pushNamed(context, '/azkar_after_prayer');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.menu_book_outlined,
                label: 'ختمة القرآن',
                onTap: () {
                  Navigator.pushNamed(context, '/quran_khatm');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.radio_button_checked,
                label: 'السبحة',
                onTap: () {
                  Navigator.pushNamed(context, '/tasbeeh');
                },
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn(delay: 400.ms);
  }

  void _playAdhan(BuildContext context) {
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
            children: [
              Text('اختر ما تريد سماعه', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.volume_up),
                title: const Text('الأذان'),
                onTap: () {
                  Navigator.pop(context);
                  final settings = Provider.of<SettingsProvider>(context, listen: false);
                  AudioService.instance.playAdhan(settings.selectedMuezzin);
                },
              ),
              ListTile(
                leading: const Icon(Icons.radio),
                title: const Text('إذاعة الصباح'),
                onTap: () {
                  Navigator.pop(context);
                  AudioService.instance.playMorningBroadcast();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

