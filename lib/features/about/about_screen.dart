import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';

/// About screen: what the app is, and the required credit for the audio that
/// comes from Wikimedia Commons (one of the two is CC BY-SA 4.0, so the
/// attribution and licence link have to be reachable inside the app).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق والحقوق')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${AppConstants.appName} — ${AppConstants.appNameEn}',
              style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('الإصدار ${AppConstants.appVersion}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 20),
          const Text(
            'تطبيق مجاني لمواقيت الصلاة والأذان والأذكار. بلا إعلانات، وبلا جمع بيانات، '
            'ولا يطلب صلاحية الإنترنت أصلاً، فكل شيء يعمل داخل جهازك.',
          ),
          const SizedBox(height: 24),
          Text('حقوق التسجيلات الصوتية',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            '• «Call to prayer by Sabah Fakhry» — ويكيميديا كومنز، ملكية عامة.\n'
            '• «The Adhan — Muslim Call to Prayer — Aaqib Azeez» — ويكيميديا كومنز، '
            'رخصة CC BY-SA 4.0 (creativecommons.org/licenses/by-sa/4.0).',
          ),
          const SizedBox(height: 12),
          const Text(
            'باقي التسجيلات الصوتية أضافها صاحب التطبيق ولم تُوثَّق مصادرها. '
            'لو أنت صاحب حقوق أحد التسجيلات، راسلنا وسيُحذف فوراً.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 24),
          Text('الخصوصية', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'التطبيق لا يجمع بيانات ولا يرسلها. الموقع يُستخدم داخل الجهاز فقط '
            'لحساب المواقيت واتجاه القبلة، والإعدادات تُحفظ على جهازك وحده.',
          ),
          const SizedBox(height: 24),
          SelectableText(
            'adamelbadwy2004@gmail.com',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
