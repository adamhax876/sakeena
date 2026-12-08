import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/services/settings_provider.dart';
import '../../core/services/hijri_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import '../../core/services/native_audio_service.dart';
import '../../core/services/native_adhan_scheduler.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/prayer_time_service.dart';
import '../about/about_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Theme Section
          _buildSectionHeader(context, 'المظهر', Icons.palette),
          Card(
            child: Column(
              children: [
                // Theme Picker
                ListTile(
                  leading: const Icon(Icons.color_lens),
                  title: const Text('اختر الثيم'),
                  subtitle: Text(
                    AppTheme.availableThemes
                        .firstWhere((t) => t.type == settings.selectedTheme)
                        .nameAr,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _showThemePicker(context, settings),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('وضع رمضان التلقائي'),
                  subtitle: const Text('تفعيل ثيم رمضان تلقائياً في الشهر الفضيل'),
                  secondary: const Icon(Icons.nightlight_round),
                  value: settings.autoRamadanMode,
                  onChanged: (value) => settings.setAutoRamadanMode(value),
                ),
              ],
            ),
          ).animate().fadeIn().slideX(),

          const SizedBox(height: 24),

          // Audio Section
          _buildSectionHeader(context, 'الصوت', Icons.volume_up),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.record_voice_over),
                  title: const Text('المؤذن'),
                  subtitle: Text(
                    AppConstants.defaultMuezzins
                        .firstWhere(
                          (m) => m['id'] == settings.selectedMuezzin,
                          orElse: () => {'name': 'الشيخ محمد رفعت'},
                        )['name']!,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _showMuezzinPicker(context, settings),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('إذاعة الصباح'),
                  subtitle: const Text('تشغيل إذاعة القرآن الساعة 7 صباحاً'),
                  secondary: const Icon(Icons.radio),
                  value: settings.morningBroadcastEnabled,
                  onChanged: (value) => settings.setMorningBroadcastEnabled(value),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 100.ms).slideX(),

          const SizedBox(height: 24),

          // Accuracy and background section
          _buildSectionHeader(context, 'الدقة والتشغيل', Icons.tune),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calculate),
                  title: const Text('طريقة حساب المواقيت'),
                  subtitle: Text(_methodName(settings.calculationMethod)),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _showMethodPicker(context, settings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('تعديل التاريخ الهجري'),
                  subtitle: Text(settings.hijriAdjust == 0
                      ? 'بدون تعديل'
                      : (settings.hijriAdjust > 0
                          ? '+${settings.hijriAdjust} يوم'
                          : '${settings.hijriAdjust} يوم')),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _showHijriPicker(context, settings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm_on),
                  title: const Text('جرّب الأذان بعد دقيقة'),
                  subtitle: const Text('اقفل التطبيق واتأكد إن الأذان بيشتغل'),
                  onTap: () async {
                    await NativeAudioService.instance.scheduleAdhanAlarm(
                      DateTime.now().add(const Duration(minutes: 1)),
                      98,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('هيشتغل الأذان بعد دقيقة. اقفل التطبيق وجرّب.')),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock_clock),
                  title: const Text('منع إغلاق الأذان عند سحب التطبيق'),
                  subtitle: const Text('ريلمي / أوبو / شاومي / فيفو'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _showKeepAliveHelp(context),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms).slideX(),

          const SizedBox(height: 24),

          // Reminders Section
          _buildSectionHeader(context, 'التذكيرات', Icons.notifications),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('إشعار وقت الصلاة الدائم'),
                  subtitle: const Text('عرض الصلاة القادمة في شريط الإشعارات'),
                  secondary: const Icon(Icons.notifications_active),
                  value: settings.persistentNotificationEnabled,
                  onChanged: (value) => settings.setPersistentNotificationEnabled(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('تذكير صيام الإثنين'),
                  subtitle: const Text('تذكير يوم الأحد مساءً'),
                  secondary: const Icon(Icons.event),
                  value: settings.mondayFastingReminder,
                  onChanged: (value) => settings.setMondayFastingReminder(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('تذكير صيام الخميس'),
                  subtitle: const Text('تذكير يوم الأربعاء مساءً'),
                  secondary: const Icon(Icons.event),
                  value: settings.thursdayFastingReminder,
                  onChanged: (value) => settings.setThursdayFastingReminder(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('تذكير الأيام البيض'),
                  subtitle: const Text('13، 14، 15 من كل شهر هجري'),
                  secondary: const Icon(Icons.brightness_5),
                  value: settings.whiteDaysReminder,
                  onChanged: (value) => settings.setWhiteDaysReminder(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('تذكير سورة الكهف'),
                  subtitle: const Text('ليلة الجمعة'),
                  secondary: const Icon(Icons.menu_book),
                  value: settings.kahfReminder,
                  onChanged: (value) => settings.setKahfReminder(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('قيام الليل'),
                  subtitle: const Text('تذكير في الثلث الأخير من الليل'),
                  secondary: const Icon(Icons.nights_stay),
                  value: settings.lastThirdReminder,
                  onChanged: (value) => settings.setLastThirdReminder(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Row(
                    children: [
                      const Text('صلاة التهجد'),
                      if (!HijriService.instance.isRamadan) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('رمضان فقط', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(HijriService.instance.isRamadan 
                    ? 'تذكير بصلاة التهجد في رمضان'
                    : 'يُفعّل تلقائياً في رمضان'),
                  secondary: Icon(Icons.self_improvement, 
                    color: HijriService.instance.isRamadan ? null : Colors.grey),
                  value: HijriService.instance.isRamadan ? settings.lastThirdReminder : false,
                  onChanged: HijriService.instance.isRamadan 
                    ? (value) => settings.setLastThirdReminder(value)
                    : null,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('أذكار بعد الصلاة'),
                  subtitle: const Text('عرض الأذكار بعد كل أذان'),
                  secondary: const Icon(Icons.auto_stories),
                  value: settings.azkarAfterPrayer,
                  onChanged: (value) => settings.setAzkarAfterPrayer(value),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms).slideX(),

          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader(context, 'حول التطبيق', Icons.info),
          _AboutSection(),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
              Row(
                children: [
                  Text(
                    'اختر الثيم',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: AppTheme.availableThemes.length,
                itemBuilder: (context, index) {
                  final theme = AppTheme.availableThemes[index];
                  final isSelected = settings.selectedTheme == theme.type;
                  return _ThemeCard(
                    theme: theme,
                    isSelected: isSelected,
                    onTap: () {
                      settings.setSelectedTheme(theme.type);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  static const Map<String, String> _methods = {
    'egyptian': 'الهيئة المصرية العامة للمساحة',
    'umm_al_qura': 'أم القرى (مكة)',
    'muslim_world_league': 'رابطة العالم الإسلامي',
    'karachi': 'جامعة العلوم الإسلامية كراتشي',
    'dubai': 'دبي',
    'kuwait': 'الكويت',
    'qatar': 'قطر',
  };

  String _methodName(String key) => _methods[key] ?? _methods['egyptian']!;

  void _showMethodPicker(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('طريقة حساب المواقيت', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ..._methods.entries.map((e) => ListTile(
                  leading: Icon(
                    settings.calculationMethod == e.key ? Icons.check_circle : Icons.circle_outlined,
                  ),
                  title: Text(e.value),
                  onTap: () async {
                    Navigator.pop(context);
                    await settings.setCalculationMethod(e.key);
                    await PrayerTimeService.instance.reloadSettings();
                    await scheduleNativeAdhanWindow();
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showHijriPicker(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('تعديل التاريخ الهجري', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            for (final d in [-2, -1, 0, 1, 2])
              ListTile(
                leading: Icon(settings.hijriAdjust == d ? Icons.check_circle : Icons.circle_outlined),
                title: Text(d == 0 ? 'بدون تعديل' : (d > 0 ? '+$d يوم' : '$d يوم')),
                onTap: () async {
                  Navigator.pop(context);
                  await settings.setHijriAdjust(d);
                  await scheduleNativeAdhanWindow();
                  await scheduleRamadanAlarmsForToday();
                  await NotificationService.instance.scheduleAllNotifications(settings);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showKeepAliveHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('عشان الأذان ميقفلش'),
        content: const Text(
          'بعض الموبايلات (ريلمي، أوبو، شاومي، فيفو) بتقفل أي تطبيق لما تسحبه من الشاشة.\n\n'
          '1. شغّل "التشغيل التلقائي" (Auto-start) لسكينة.\n'
          '2. من إعدادات البطارية اختار "بدون قيود".\n'
          '3. افتح الأخيرة (Recents) واضغط مطولاً على سكينة واختار "قفل" (Lock).\n\n'
          'بعد كده اضغط "جرّب الأذان بعد دقيقة" واتأكد.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
          ElevatedButton(
            onPressed: () async {
              await NativeAudioService.instance.openAutoStartSettings();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('افتح الإعدادات'),
          ),
        ],
      ),
    );
  }

  void _showMuezzinPicker(BuildContext context, SettingsProvider settings) {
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

class _ThemeCard extends StatelessWidget {
  final ThemeInfo theme;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.theme,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? theme.primaryColor
                : Colors.grey.withOpacity(0.3),
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: theme.primaryColor.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Color preview
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.primaryColor,
                    theme.secondaryColor,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.primaryColor.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                theme.icon,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              theme.nameAr,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? theme.primaryColor : null,
              ),
              textAlign: TextAlign.center,
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 16,
              ),
          ],
        ),
      ),
    );
  }
}

/// Simple About section
class _AboutSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.mosque),
            title: const Text(AppConstants.appName),
            subtitle: Text('الإصدار ${AppConstants.appVersion}'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('عن التطبيق والحقوق'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('تقييم التطبيق'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {},
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('مشاركة التطبيق'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {},
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.email),
            title: const Text('تواصل معنا'),
            subtitle: const Text('adamelbadwy2004@gmail.com'),
            trailing: const Icon(Icons.copy),
            onTap: () {
              // Copy email to clipboard
              Clipboard.setData(const ClipboardData(text: 'adamelbadwy2004@gmail.com'));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم نسخ البريد الإلكتروني'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideX();
  }
}

