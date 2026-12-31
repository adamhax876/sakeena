import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/utils/arabic_digits.dart';

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // أذكار بعد الصلاة
  final List<Map<String, dynamic>> _azkarAfterPrayer = [
    {'text': 'أستغفر الله', 'count': 3},
    {'text': 'اللهم أنت السلام ومنك السلام تباركت يا ذا الجلال والإكرام', 'count': 1},
    {'text': 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، اللهم لا مانع لما أعطيت ولا معطي لما منعت ولا ينفع ذا الجد منك الجد', 'count': 1},
    {'text': 'سبحان الله', 'count': 33},
    {'text': 'الحمد لله', 'count': 33},
    {'text': 'الله أكبر', 'count': 33},
    {'text': 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير', 'count': 1},
    {'text': 'آية الكرسي: اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلاَّ بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلاَ يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلاَّ بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالأَرْضَ وَلاَ يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ', 'count': 1, 'isLong': true},
  ];

  // أذكار الصباح
  final List<Map<String, dynamic>> _azkarMorning = [
    {'text': 'آية الكرسي', 'count': 1, 'isLong': true},
    {'text': 'قُلْ هُوَ اللَّهُ أَحَدٌ، اللَّهُ الصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ', 'count': 3},
    {'text': 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ مِن شَرِّ مَا خَلَقَ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ', 'count': 3},
    {'text': 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ إِلَهِ النَّاسِ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ مِنَ الْجِنَّةِ وَ النَّاسِ', 'count': 3},
    {'text': 'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير', 'count': 1},
    {'text': 'اللهم بك أصبحنا، وبك أمسينا، وبك نحيا، وبك نموت، وإليك النشور', 'count': 1},
    {'text': 'اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك علي، وأبوء لك بذنبي فاغفر لي، فإنه لا يغفر الذنوب إلا أنت', 'count': 1},
    {'text': 'اللهم إني أصبحت أشهدك، وأشهد حملة عرشك، وملائكتك، وجميع خلقك، أنك أنت الله لا إله إلا أنت وحدك لا شريك لك، وأن محمداً عبدك ورسولك', 'count': 4},
    {'text': 'اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت', 'count': 3},
    {'text': 'بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم', 'count': 3},
    {'text': 'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم', 'count': 7},
    {'text': 'اللهم إني أسألك العفو والعافية في الدنيا والآخرة', 'count': 3},
    {'text': 'اللهم إني أعوذ بك من الهم والحزن، وأعوذ بك من العجز والكسل، وأعوذ بك من الجبن والبخل، وأعوذ بك من غلبة الدين وقهر الرجال', 'count': 1},
  ];

  // أذكار المساء
  final List<Map<String, dynamic>> _azkarEvening = [
    {'text': 'آية الكرسي', 'count': 1, 'isLong': true},
    {'text': 'قُلْ هُوَ اللَّهُ أَحَدٌ، اللَّهُ الصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ', 'count': 3},
    {'text': 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ مِن شَرِّ مَا خَلَقَ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ', 'count': 3},
    {'text': 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ إِلَهِ النَّاسِ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ مِنَ الْجِنَّةِ وَ النَّاسِ', 'count': 3},
    {'text': 'أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير', 'count': 1},
    {'text': 'اللهم بك أمسينا، وبك أصبحنا، وبك نحيا، وبك نموت، وإليك المصير', 'count': 1},
    {'text': 'اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك علي، وأبوء لك بذنبي فاغفر لي، فإنه لا يغفر الذنوب إلا أنت', 'count': 1},
    {'text': 'اللهم إني أمسيت أشهدك، وأشهد حملة عرشك، وملائكتك، وجميع خلقك، أنك أنت الله لا إله إلا أنت وحدك لا شريك لك، وأن محمداً عبدك ورسولك', 'count': 4},
    {'text': 'أعوذ بكلمات الله التامات من شر ما خلق', 'count': 3},
  ];

  // دعاء الإفطار
  final List<Map<String, dynamic>> _iftarDua = [
    {'text': 'بسم الله', 'count': 1},
    {'text': 'اللهم لك صمت وعلى رزقك أفطرت', 'count': 1},
    {'text': 'ذهب الظمأ وابتلت العروق وثبت الأجر إن شاء الله', 'count': 1},
  ];

  // أذكار النوم
  final List<Map<String, dynamic>> _azkarSleep = [
    {'text': 'باسمك اللهم أموت وأحيا', 'count': 1},
    {'text': 'اللهم باسمك ربي وضعت جنبي، وبك أرفعه، فإن أمسكت نفسي فارحمها، وإن أرسلتها فاحفظها بما تحفظ به عبادك الصالحين', 'count': 1},
    {'text': 'اللهم إني أسلمت نفسي إليك، ووجهت وجهي إليك، وفوضت أمري إليك، وألجأت ظهري إليك، رغبة ورهبة إليك، لا ملجأ ولا منجى منك إلا إليك', 'count': 1},
    {'text': 'آية الكرسي', 'count': 1, 'isLong': true},
    {'text': 'سورة الإخلاص والمعوذتين، ثم امسح بهما جسدك', 'count': 3},
    {'text': 'سبحان الله', 'count': 33},
    {'text': 'الحمد لله', 'count': 33},
    {'text': 'الله أكبر', 'count': 34},
    {'text': 'اللهم قني عذابك يوم تبعث عبادك', 'count': 1},
  ];

  // أذكار الاستيقاظ
  final List<Map<String, dynamic>> _azkarWakeUp = [
    {'text': 'الحمد لله الذي أحيانا بعد ما أماتنا وإليه النشور', 'count': 1},
    {'text': 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير، سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر، ولا حول ولا قوة إلا بالله العلي العظيم، رب اغفر لي', 'count': 1},
  ];

  // أدعية متنوعة
  final List<Map<String, dynamic>> _generalDuas = [
    {'text': 'رب اغفر لي وتب عليّ إنك أنت التواب الرحيم', 'count': 100},
    {'text': 'سبحان الله وبحمده، سبحان الله العظيم', 'count': 100},
    {'text': 'لا حول ولا قوة إلا بالله', 'count': 100},
    {'text': 'اللهم صل وسلم على نبينا محمد', 'count': 100},
    {'text': 'أستغفر الله وأتوب إليه', 'count': 100},
    {'text': 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار', 'count': 1},
    {'text': 'اللهم إني أسألك الهدى والتقى والعفاف والغنى', 'count': 1},
    {'text': 'اللهم أصلح لي ديني الذي هو عصمة أمري، وأصلح لي دنياي التي فيها معاشي، وأصلح لي آخرتي التي فيها معادي، واجعل الحياة زيادة لي في كل خير، واجعل الموت راحة لي من كل شر', 'count': 1},
    {'text': 'يا مقلب القلوب ثبت قلبي على دينك', 'count': 3},
    {'text': 'اللهم إني أعوذ بك من زوال نعمتك، وتحول عافيتك، وفجاءة نقمتك، وجميع سخطك', 'count': 1},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأذكار'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'بعد الصلاة'),
            Tab(text: 'أذكار الصباح'),
            Tab(text: 'أذكار المساء'),
            Tab(text: 'أذكار النوم'),
            Tab(text: 'الاستيقاظ'),
            Tab(text: 'أدعية متنوعة'),
            Tab(text: 'دعاء الإفطار'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAzkarList(_azkarAfterPrayer, 'أذكار بعد الصلاة'),
          _buildAzkarList(_azkarMorning, 'أذكار الصباح'),
          _buildAzkarList(_azkarEvening, 'أذكار المساء'),
          _buildAzkarList(_azkarSleep, 'أذكار النوم'),
          _buildAzkarList(_azkarWakeUp, 'الاستيقاظ'),
          _buildAzkarList(_generalDuas, 'أدعية متنوعة'),
          _buildAzkarList(_iftarDua, 'دعاء الإفطار'),
        ],
      ),
    );
  }

  Widget _buildAzkarList(List<Map<String, dynamic>> azkar, String title) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: azkar.length,
      itemBuilder: (context, index) {
        final item = azkar[index];
        return _AzkarCard(
          text: item['text'] as String,
          count: item['count'] as int,
          isLong: item['isLong'] == true,
          index: index,
        );
      },
    );
  }
}

class _AzkarCard extends StatefulWidget {
  final String text;
  final int count;
  final bool isLong;
  final int index;

  const _AzkarCard({
    required this.text,
    required this.count,
    required this.isLong,
    required this.index,
  });

  @override
  State<_AzkarCard> createState() => _AzkarCardState();
}

class _AzkarCardState extends State<_AzkarCard> {
  late int _remainingCount;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _remainingCount = widget.count;
  }

  void _decrementCount() {
    if (_remainingCount > 0) {
      setState(() {
        _remainingCount--;
        if (_remainingCount == 0) {
          _completed = true;
        }
      });
    }
  }

  void _resetCount() {
    setState(() {
      _remainingCount = widget.count;
      _completed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: _decrementCount,
        onLongPress: _resetCount,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _completed
                ? Colors.green.withOpacity(0.2)
                : Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _completed
                  ? Colors.green
                  : Theme.of(context).colorScheme.primary.withOpacity(0.2),
              width: _completed ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.text,
                style: TextStyle(
                  fontSize: widget.isLong ? 14 : 16,
                  height: 1.8,
                  color: _completed ? Colors.green.shade700 : null,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _completed
                          ? Colors.green
                          : Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _completed ? Icons.check : Icons.touch_app,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _completed
                              ? 'تم ✓'
                              : '${arabicDigits(_remainingCount)} / ${arabicDigits(widget.count)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate(delay: Duration(milliseconds: 50 * widget.index)).fadeIn().slideX();
  }
}
