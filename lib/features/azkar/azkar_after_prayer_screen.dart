import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/services/settings_provider.dart';
import '../../core/theme/app_theme.dart';

class AzkarAfterPrayerScreen extends StatelessWidget {
  const AzkarAfterPrayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('أذكار ما بعد الصلاة'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Introduction Card
            _buildHeaderCard(context),
            
            const SizedBox(height: 16),
            
            // Azkar Categories
            _buildAzkarSection(
              context,
              title: 'الاستغفار ثلاث مرات',
              icon: Icons.favorite,
              azkar: [
                AzkarItem(
                  text: 'أَسْتَغْفِرُ اللَّهَ',
                  translation: 'أطلب المغفرة من الله',
                  count: 3,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            _buildAzkarSection(
              context,
              title: 'التسبيح والتحميد والتكبير',
              icon: Icons.star,
              azkar: [
                AzkarItem(
                  text: 'سُبْحَانَ اللَّهِ',
                  translation: 'تنزيه الله عن كل نقص',
                  count: 33,
                ),
                AzkarItem(
                  text: 'الْحَمْدُ لِلَّهِ',
                  translation: 'الثناء والشكر لله',
                  count: 33,
                ),
                AzkarItem(
                  text: 'اللَّهُ أَكْبَرُ',
                  translation: 'الله أعظم من كل شيء',
                  count: 33,
                ),
                AzkarItem(
                  text: 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
                  translation: 'ختام التسبيح - تمام المائة',
                  count: 1,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            _buildAzkarSection(
              context,
              title: 'آية الكرسي',
              icon: Icons.auto_awesome,
              azkar: [
                AzkarItem(
                  text: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
                  translation: 'سورة البقرة - الآية 255',
                  count: 1,
                  isQuran: true,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            _buildAzkarSection(
              context,
              title: 'المعوذات',
              icon: Icons.shield,
              azkar: [
                AzkarItem(
                  text: 'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
                  translation: 'سورة الإخلاص',
                  count: 1,
                  isQuran: true,
                ),
                AzkarItem(
                  text: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
                  translation: 'سورة الفلق',
                  count: 1,
                  isQuran: true,
                ),
                AzkarItem(
                  text: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ',
                  translation: 'سورة الناس',
                  count: 1,
                  isQuran: true,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            _buildAzkarSection(
              context,
              title: 'أذكار متنوعة',
              icon: Icons.bookmark,
              azkar: [
                AzkarItem(
                  text: 'اللَّهُمَّ أَنْتَ السَّلَامُ، وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
                  translation: 'يقال مباشرة بعد السلام من الصلاة',
                  count: 1,
                ),
                AzkarItem(
                  text: 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ. اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ',
                  translation: 'دعاء بعد الصلاة',
                  count: 1,
                ),
                AzkarItem(
                  text: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
                  translation: 'كنز من كنوز الجنة',
                  count: 0, // No specific count
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Hadith Card
            _buildHadithCard(context),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context) {
    return Card(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.1),
              Theme.of(context).colorScheme.primary.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.mosque,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'أذكار ما بعد الصلاة',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'اقرأ هذه الأذكار بعد كل صلاة لتنال الأجر العظيم',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildAzkarSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<AzkarItem> azkar,
  }) {
    return Card(
      child: ExpansionTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        initiallyExpanded: true,
        children: azkar.map((item) => _buildAzkarTile(context, item)).toList(),
      ),
    ).animate().fadeIn(delay: 100.ms).slideX(begin: 0.05);
  }

  Widget _buildAzkarTile(BuildContext context, AzkarItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    final accentColor = Theme.of(context).colorScheme.secondary;
    
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isDark 
            ? Colors.white.withOpacity(0.05)
            : (item.isQuran ? accentColor.withOpacity(0.08) : Colors.grey.withOpacity(0.05)),
        borderRadius: BorderRadius.circular(12),
        border: item.isQuran 
            ? Border.all(color: accentColor.withOpacity(0.3), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Arabic Text
          Text(
            item.text,
            style: TextStyle(
              fontSize: item.isQuran ? 20 : 18,
              fontWeight: FontWeight.w500,
              height: 2,
              color: textColor,
              fontFamily: item.isQuran ? 'Amiri' : null,
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
          
          if (item.translation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.translation,
              style: TextStyle(
                fontSize: 12,
                color: accentColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          
          if (item.count > 0) ...[
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(isDark ? 0.3 : 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.count == 1 ? 'مرة واحدة' : '${item.count} مرات',
                  style: TextStyle(
                    color: isDark ? Colors.white : accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHadithCard(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.format_quote, size: 32),
            const SizedBox(height: 8),
            const Text(
              'قال رسول الله ﷺ:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              '"مَن قرأ آيةَ الكُرسِيِّ دُبُرَ كُلِّ صلاةٍ مَكْتوبةٍ، لم يَمْنَعْهُ مِن دُخُولِ الجَنَّةِ إلَّا أنْ يَمُوتَ"',
              style: TextStyle(
                fontSize: 16,
                fontStyle: FontStyle.italic,
                height: 1.8,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'رواه النسائي وصححه الألباني',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 300.ms);
  }
}

class AzkarItem {
  final String text;
  final String translation;
  final int count;
  final bool isQuran;

  const AzkarItem({
    required this.text,
    this.translation = '',
    this.count = 0,
    this.isQuran = false,
  });
}
