import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/services/native_audio_service.dart';

/// Shows the three things that decide whether the adhan actually fires, with
/// their live state, instead of leaving the user to find them in system menus.
///
/// Xiaomi and realme both force-stop apps that are swiped out of recents, and
/// neither OEM autostart switch is covered by a standard Android permission, so
/// the screen has to name the setting and open the page.
class AlarmReliabilityScreen extends StatefulWidget {
  const AlarmReliabilityScreen({super.key});

  @override
  State<AlarmReliabilityScreen> createState() => _AlarmReliabilityScreenState();
}

class _AlarmReliabilityScreenState extends State<AlarmReliabilityScreen> {
  bool _loading = true;
  bool _exactAlarm = false;
  bool _batteryFree = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final exact = await Permission.scheduleExactAlarm.status;
    final battery = await Permission.ignoreBatteryOptimizations.status;
    if (!mounted) return;
    setState(() {
      _exactAlarm = exact.isGranted;
      _batteryFree = battery.isGranted;
      _loading = false;
    });
  }

  Future<void> _request(Permission permission) async {
    final status = await permission.request();
    if (!mounted) return;
    await _refresh();
    if (!status.isGranted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('محتاج تسمح بيها من إعدادات الموبايل')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('خلّي الأذان يشتغل')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'سكينة لازم تفضل شغالة في الخلفية عشان الأذان ييجي في وقته. '
                  'على شاومي وريلمي فيه إعدادات لازم تظبطها بنفسك، لأن النظام '
                  'بيقفل التطبيقات اللي بتتشال من قائمة التطبيقات الأخيرة.',
                  style: TextStyle(fontSize: 15, height: 1.6),
                ),
                const SizedBox(height: 16),
                _StatusCard(
                  title: 'المنبه الدقيق',
                  subtitle: 'من غيره الأذان ممكن يتأخر',
                  granted: _exactAlarm,
                  onAllow: () => _request(Permission.scheduleExactAlarm),
                ),
                _StatusCard(
                  title: 'البطارية',
                  subtitle: 'اختار "بدون قيود" عشان النظام ما يوقفش التطبيق',
                  granted: _batteryFree,
                  onAllow: () => _request(Permission.ignoreBatteryOptimizations),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.restart_alt),
                    title: const Text('التشغيل التلقائي'),
                    subtitle: const Text('إعداد خاص بشاومي وريلمي، مفيش صلاحية بتعمله لوحدها'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () async {
                      final opened = await NativeAudioService.instance.openAutoStartSettings();
                      if (!mounted) return;
                      if (opened == 'none') {
                        await openAppSettings();
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),
                const Text('شاومي (MIUI / HyperOS)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                const Text(
                  'الإعدادات ← التطبيقات ← الصلاحيات ← التشغيل التلقائي ← سكينة: شغّله.\n'
                  'وبعدين من إعدادات البطارية اختار لسكينة "بدون قيود".',
                  style: TextStyle(fontSize: 14, height: 1.6),
                ),
                const SizedBox(height: 16),
                const Text('ريلمي (realme UI)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                const Text(
                  'الإعدادات ← البطارية ← استهلاك البطارية ← سكينة ← "اسمح بالنشاط في الخلفية".\n'
                  'في realme UI 6 و 7: الإعدادات ← البطارية ← إعدادات توفير الطاقة ← '
                  'إدارة بطارية التطبيقات ← سكينة.',
                  style: TextStyle(fontSize: 14, height: 1.6),
                ),
                const SizedBox(height: 16),
                const Text('وعلى الاتنين',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                const Text(
                  'افتح قائمة التطبيقات الأخيرة، اضغط مطوّل على كارت سكينة واختار القفل، '
                  'عشان ما يتقفلش لما تعمل سوايب.',
                  style: TextStyle(fontSize: 14, height: 1.6),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('اتأكد تاني'),
                ),
              ],
            ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onAllow,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          granted ? Icons.check_circle : Icons.error_outline,
          color: granted ? Colors.green : Colors.orange,
        ),
        title: Text(title),
        subtitle: Text(granted ? 'تمام' : subtitle),
        trailing: granted
            ? null
            : TextButton(onPressed: onAllow, child: const Text('اسمح')),
      ),
    );
  }
}
