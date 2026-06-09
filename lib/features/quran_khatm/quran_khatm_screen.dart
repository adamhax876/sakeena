import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranKhatmScreen extends StatefulWidget {
  const QuranKhatmScreen({super.key});

  @override
  State<QuranKhatmScreen> createState() => _QuranKhatmScreenState();
}

class _QuranKhatmScreenState extends State<QuranKhatmScreen> {
  int _currentJuz = 1;
  int _targetDays = 30;
  DateTime? _startDate;
  List<bool> _completedJuz = List.filled(30, false);
  
  static const String _keyCurrentJuz = 'quran_khatm_current_juz';
  static const String _keyStartDate = 'quran_khatm_start_date';
  static const String _keyTargetDays = 'quran_khatm_target_days';
  static const String _keyCompletedJuz = 'quran_khatm_completed';

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentJuz = prefs.getInt(_keyCurrentJuz) ?? 1;
      _targetDays = prefs.getInt(_keyTargetDays) ?? 30;
      final startDateStr = prefs.getString(_keyStartDate);
      if (startDateStr != null) {
        _startDate = DateTime.parse(startDateStr);
      }
      final completedStr = prefs.getString(_keyCompletedJuz);
      if (completedStr != null) {
        _completedJuz = completedStr.split(',').map((e) => e == '1').toList();
        if (_completedJuz.length != 30) {
          _completedJuz = List.filled(30, false);
        }
      }
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCurrentJuz, _currentJuz);
    await prefs.setInt(_keyTargetDays, _targetDays);
    if (_startDate != null) {
      await prefs.setString(_keyStartDate, _startDate!.toIso8601String());
    }
    await prefs.setString(
      _keyCompletedJuz,
      _completedJuz.map((e) => e ? '1' : '0').join(','),
    );
  }

  void _startNewKhatm() {
    setState(() {
      _startDate = DateTime.now();
      _currentJuz = 1;
      _completedJuz = List.filled(30, false);
    });
    _saveProgress();
  }

  void _completeJuz(int juzIndex) {
    setState(() {
      _completedJuz[juzIndex] = !_completedJuz[juzIndex];
      _currentJuz = _completedJuz.where((e) => e).length + 1;
      if (_currentJuz > 30) _currentJuz = 30;
    });
    _saveProgress();
  }

  void _resetProgress() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إعادة التقدم'),
        content: const Text('هل أنت متأكد من إعادة تعيين تقدم الختمة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _startNewKhatm();
            },
            child: const Text('إعادة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _completedJuz.where((e) => e).length;
    final progress = completedCount / 30;
    final remainingJuz = 30 - completedCount;
    
    int daysElapsed = 0;
    int remainingDays = _targetDays;
    if (_startDate != null) {
      daysElapsed = DateTime.now().difference(_startDate!).inDays;
      remainingDays = _targetDays - daysElapsed;
      if (remainingDays < 0) remainingDays = 0;
    }

    final juzPerDay = remainingDays > 0 ? (remainingJuz / remainingDays).ceil() : remainingJuz;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مؤقت ختم القرآن'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetProgress,
            tooltip: 'إعادة التقدم',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Progress Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primary.withOpacity(0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.menu_book,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$completedCount / 30 جزء',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${(progress * 100).toInt()}% مكتمل',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn().scale(),

            const SizedBox(height: 24),

            // Stats Row
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.calendar_today,
                    title: 'الأيام المتبقية',
                    value: '$remainingDays',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.book,
                    title: 'أجزاء اليوم',
                    value: '$juzPerDay',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.timelapse,
                    title: 'الأيام المنقضية',
                    value: '$daysElapsed',
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 24),

            // Target Days Setting
            if (_startDate == null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'ابدأ ختمة جديدة',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('الهدف:'),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Slider(
                              value: _targetDays.toDouble(),
                              min: 7,
                              max: 60,
                              divisions: 53,
                              label: '$_targetDays يوم',
                              onChanged: (value) {
                                setState(() {
                                  _targetDays = value.toInt();
                                });
                              },
                            ),
                          ),
                          Text('$_targetDays يوم'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _startNewKhatm,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('ابدأ الختمة'),
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms),
            ],

            const SizedBox(height: 24),

            // Juz Grid
            Text(
              'الأجزاء',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                childAspectRatio: 1,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: 30,
              itemBuilder: (context, index) {
                final isCompleted = _completedJuz[index];
                return _JuzButton(
                  juzNumber: index + 1,
                  isCompleted: isCompleted,
                  onTap: () => _completeJuz(index),
                ).animate(delay: Duration(milliseconds: 20 * index)).fadeIn().scale();
              },
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _JuzButton extends StatelessWidget {
  final int juzNumber;
  final bool isCompleted;
  final VoidCallback onTap;

  const _JuzButton({
    required this.juzNumber,
    required this.isCompleted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isCompleted
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: isCompleted
                ? null
                : Border.all(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  ),
          ),
          child: Center(
            child: Text(
              '$juzNumber',
              style: TextStyle(
                color: isCompleted ? Colors.white : null,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
