import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/arabic_digits.dart';

/// Quran khatm planner: pick a number of days, then tick off the 30 juz as you
/// read them. Progress and the plan start date are saved locally.
class QuranKhatmScreen extends StatefulWidget {
  const QuranKhatmScreen({super.key});

  @override
  State<QuranKhatmScreen> createState() => _QuranKhatmScreenState();
}

class _QuranKhatmScreenState extends State<QuranKhatmScreen> {
  static const int totalJuz = 30;
  static const int minDays = 7;
  static const int maxDays = 60;

  static const String _keyCurrentJuz = 'quran_khatm_current_juz';
  static const String _keyStartDate = 'quran_khatm_start_date';
  static const String _keyTargetDays = 'quran_khatm_target_days';
  static const String _keyCompletedJuz = 'quran_khatm_completed';
  static const String _keyCompletedOn = 'quran_khatm_completed_on';

  bool _loading = true;
  int _targetDays = 30;
  DateTime? _startDate;
  DateTime? _completedOn;
  List<bool> _completed = List<bool>.filled(totalJuz, false);

  // Days picked in the "new khatm" dialog before it is started.
  int _draftDays = 30;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  // ---------------------------------------------------------------- storage

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final completedStr = prefs.getString(_keyCompletedJuz);
    var completed = List<bool>.filled(totalJuz, false);
    if (completedStr != null) {
      final parts = completedStr.split(',');
      if (parts.length == totalJuz) {
        completed = parts.map((e) => e.trim() == '1').toList();
      }
    }

    DateTime? start;
    final startStr = prefs.getString(_keyStartDate);
    if (startStr != null) {
      start = DateTime.tryParse(startStr);
    }
    DateTime? completedOn;
    final completedOnStr = prefs.getString(_keyCompletedOn);
    if (completedOnStr != null) {
      completedOn = DateTime.tryParse(completedOnStr);
    }

    final target = (prefs.getInt(_keyTargetDays) ?? 30).clamp(minDays, maxDays);

    if (!mounted) return;
    setState(() {
      _completed = completed;
      _startDate = start == null ? null : _dateOnly(start);
      _completedOn = completedOn == null ? null : _dateOnly(completedOn);
      _targetDays = target;
      _draftDays = target;
      _loading = false;
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTargetDays, _targetDays);
    await prefs.setString(
      _keyCompletedJuz,
      _completed.map((e) => e ? '1' : '0').join(','),
    );
    // Kept in step with the ticked juz so nothing that reads the old key sees
    // a stale position.
    await prefs.setInt(_keyCurrentJuz, _currentJuz);
    if (_startDate != null) {
      await prefs.setString(_keyStartDate, _startDate!.toIso8601String());
    } else {
      await prefs.remove(_keyStartDate);
    }
    if (_completedOn != null) {
      await prefs.setString(_keyCompletedOn, _completedOn!.toIso8601String());
    } else {
      await prefs.remove(_keyCompletedOn);
    }
  }

  // ------------------------------------------------------------------ dates

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  int get _completedCount => _completed.where((e) => e).length;

  int get _currentJuz {
    final done = _completedCount;
    if (done >= totalJuz) return totalJuz;
    return done + 1;
  }

  bool get _isStarted => _startDate != null;

  bool get _isFinished => _completedCount >= totalJuz;

  /// Calendar days since the khatm started. Counting by date, not by hours, so
  /// starting at 11 PM does not leave the plan a day behind the next morning.
  int get _daysElapsed {
    if (_startDate == null) return 0;
    final diff = _dateOnly(DateTime.now()).difference(_startDate!).inDays;
    return diff < 0 ? 0 : diff;
  }

  int get _remainingDays {
    final left = _targetDays - _daysElapsed;
    return left < 0 ? 0 : left;
  }

  DateTime? get _lastDay {
    if (_startDate == null) return null;
    return _startDate!.add(Duration(days: _targetDays - 1));
  }

  int get _juzPerDay {
    final remaining = totalJuz - _completedCount;
    if (remaining <= 0) return 0;
    final days = _remainingDays <= 0 ? remaining : _remainingDays;
    return (remaining / days).ceil();
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormat('d MMMM yyyy', 'ar').format(date);
    } catch (_) {
      return DateFormat('d MMMM yyyy').format(date);
    }
  }

  // ----------------------------------------------------------------- actions

  void _startNewKhatm() {
    setState(() {
      _startDate = _dateOnly(DateTime.now());
      _completed = List<bool>.filled(totalJuz, false);
      _completedOn = null;
    });
    _saveProgress();
  }

  void _changeTargetDays(int days) {
    setState(() => _targetDays = days.clamp(minDays, maxDays));
    _saveProgress();
  }

  void _toggleJuz(int index) {
    setState(() {
      _completed[index] = !_completed[index];
      _completedOn = _completedCount >= totalJuz ? _dateOnly(DateTime.now()) : null;
    });
    _saveProgress();
    if (_isFinished) {
      _showFinishedDialog();
    }
  }

  void _confirmResetProgress() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إعادة تعيين التقدم'),
        content: const Text(
          'سيتم إلغاء تحديد كل الأجزاء، وتفضل مدة الختمة زي ما هي. هل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() {
                _completed = List<bool>.filled(totalJuz, false);
                _completedOn = null;
              });
              _saveProgress();
            },
            child: const Text('إعادة التعيين'),
          ),
        ],
      ),
    );
  }

  void _showNewKhatmDialog() {
    _draftDays = _targetDays;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('ختمة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('كم يوم تريد أن تختم القرآن فيهم؟'),
              const SizedBox(height: 8),
              Text(
                '${arabicDigits(_draftDays)} يوم',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Slider(
                value: _draftDays.toDouble(),
                min: minDays.toDouble(),
                max: maxDays.toDouble(),
                divisions: maxDays - minDays,
                label: '${arabicDigits(_draftDays)} يوم',
                onChanged: (value) {
                  setDialogState(() => _draftDays = value.round());
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                setState(() => _targetDays = _draftDays);
                _startNewKhatm();
              },
              child: const Text('ابدأ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFinishedDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ختمة مكتملة 🎉'),
        content: const Text(
          'ما شاء الله، أتممت ختم القرآن كاملًا. تقبل الله منك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إغلاق'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showNewKhatmDialog();
            },
            child: const Text('ختمة جديدة'),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- view

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ختمة القرآن'),
        actions: [
          if (_isStarted)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'reset') _confirmResetProgress();
                if (value == 'new') _showNewKhatmDialog();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'new', child: Text('ختمة جديدة')),
                PopupMenuItem(value: 'reset', child: Text('إعادة تعيين التقدم')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_isStarted
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: _buildStartCard(context),
                  ),
                )
              : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isStarted)
                    _buildStartCard(context)
                  else ...[
                    _buildProgressCard(context),
                    const SizedBox(height: 16),
                    _buildStatsRow(context),
                    const SizedBox(height: 12),
                    _buildPlanLine(context),
                    const SizedBox(height: 20),
                    _buildJuzGrid(context),
                  ],
                ],
              ),
            ),
    );
  }

  /// Whole-number wording only: a decimal like "1.0" reorders badly in an
  /// Arabic paragraph.
  String _perDayLabel(int days) {
    if (days >= totalJuz) {
      final every = (days / totalJuz).round();
      return every == 1 ? 'جزء كل يوم' : 'جزء كل ${arabicDigits(every)} أيام';
    }
    final perDay = (totalJuz / days).ceil();
    return perDay == 1 ? 'جزء كل يوم' : '${arabicDigits(perDay)} أجزاء في اليوم';
  }

  Widget _buildStartCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.menu_book, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              'ابدأ ختمة جديدة',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'حدد في كم يوم تريد أن تختم القرآن، والتطبيق يحسب لك نصيب كل يوم.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              '${arabicDigits(_draftDays)} يوم',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Slider(
              value: _draftDays.toDouble(),
              min: minDays.toDouble(),
              max: maxDays.toDouble(),
              divisions: maxDays - minDays,
              label: '${arabicDigits(_draftDays)} يوم',
              onChanged: (value) => setState(() => _draftDays = value.round()),
            ),
            Text(
              _perDayLabel(_draftDays),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _targetDays = _draftDays;
                  _startNewKhatm();
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('ابدأ الختمة'),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(),
    );
  }

  Widget _buildProgressCard(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _completedCount / totalJuz;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            _isFinished ? Icons.verified : Icons.menu_book,
            size: 40,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            '${arabicDigits(_completedCount)} / ${arabicDigits(totalJuz)} جزء',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _isFinished
                ? 'أتممت الختمة، تقبل الله'
                : '${arabicDigits((progress * 100).round())}% مكتمل',
            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.book_outlined,
              title: 'الأجزاء المتبقية',
              value: arabicDigits(totalJuz - _completedCount),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              icon: Icons.today_outlined,
              title: 'أجزاء اليوم',
              value: arabicDigits(_juzPerDay),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              icon: Icons.timelapse,
              title: 'الأيام المتبقية',
              value: arabicDigits(_isFinished ? 0 : _remainingDays),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanLine(BuildContext context) {
    final theme = Theme.of(context);
    final lastDay = _lastDay;
    final dayNumber = _daysElapsed + 1;
    final String plan;
    if (_isFinished) {
      plan = _completedOn != null
          ? 'اكتملت في ${_formatDate(_completedOn!)}'
          : 'اكتملت الختمة';
    } else if (_remainingDays <= 0) {
      plan = 'انتهت المدة المحددة، وأمامك '
          '${arabicDigits(totalJuz - _completedCount)} جزء';
    } else {
      plan = 'اليوم ${arabicDigits(dayNumber)} من ${arabicDigits(_targetDays)}'
          '${lastDay != null ? ' · تنتهي في ${_formatDate(lastDay)}' : ''}';
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            plan,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
        if (!_isFinished)
          TextButton(
            onPressed: () => _showTargetDialog(context),
            child: const Text('تعديل المدة'),
          ),
      ],
    );
  }

  void _showTargetDialog(BuildContext context) {
    var days = _targetDays;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('مدة الختمة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${arabicDigits(days)} يوم',
                  style: Theme.of(context).textTheme.headlineSmall),
              Slider(
                value: days.toDouble(),
                min: minDays.toDouble(),
                max: maxDays.toDouble(),
                divisions: maxDays - minDays,
                label: '${arabicDigits(days)} يوم',
                onChanged: (value) {
                  setDialogState(() => days = value.round());
                },
              ),
              Text(
                'تقدمك الحالي لن يُمسح.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _changeTargetDays(days);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJuzGrid(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('الأجزاء', style: theme.textTheme.headlineMedium),
            const Spacer(),
            if (!_isFinished)
              Text(
                'ابدأ بالجزء ${arabicDigits(_currentJuz)}',
                style: theme.textTheme.bodySmall,
              ),
          ],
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
          itemCount: totalJuz,
          itemBuilder: (context, index) {
            return _JuzButton(
              juzNumber: index + 1,
              isCompleted: _completed[index],
              onTap: () => _toggleJuz(index),
            );
          },
        ),
      ],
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
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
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
    final theme = Theme.of(context);
    final cardColor = theme.cardTheme.color ?? theme.colorScheme.surface;
    return Material(
      color: isCompleted ? theme.colorScheme.primary : cardColor,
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
                    color: theme.colorScheme.primary.withOpacity(0.3),
                  ),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  arabicDigits(juzNumber),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isCompleted ? Colors.white : null,
                  ),
                ),
              ),
              if (isCompleted)
                Positioned(
                  top: 3,
                  left: 3,
                  child: Icon(
                    Icons.check_circle,
                    size: 13,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
