import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/arabic_digits.dart';

/// Home-screen card that opens the Quran khatm planner and shows where the
/// reader has got to. It reads the same saved keys as the khatm screen.
class KhatmCard extends StatefulWidget {
  const KhatmCard({super.key});

  @override
  State<KhatmCard> createState() => _KhatmCardState();
}

class _KhatmCardState extends State<KhatmCard> {
  static const int _totalJuz = 30;

  bool _started = false;
  int _completedCount = 0;
  int _targetDays = 30;
  int _remainingDays = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final completedStr = prefs.getString('quran_khatm_completed');
    var completed = 0;
    if (completedStr != null) {
      final parts = completedStr.split(',');
      if (parts.length == _totalJuz) {
        completed = parts.where((e) => e.trim() == '1').length;
      }
    }
    final startStr = prefs.getString('quran_khatm_start_date');
    DateTime? start = startStr == null ? null : DateTime.tryParse(startStr);
    final target = (prefs.getInt('quran_khatm_target_days') ?? 30).clamp(7, 60);

    var remaining = 0;
    if (start != null) {
      final startDay = DateTime(start.year, start.month, start.day);
      final today = DateTime.now();
      final todayDay = DateTime(today.year, today.month, today.day);
      final elapsed = todayDay.difference(startDay).inDays;
      remaining = target - elapsed;
      if (remaining < 0) remaining = 0;
    }

    if (!mounted) return;
    setState(() {
      _started = start != null;
      _completedCount = completed;
      _targetDays = target;
      _remainingDays = remaining;
    });
  }

  Future<void> _open() async {
    await Navigator.pushNamed(context, '/quran_khatm');
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _completedCount / _totalJuz;
    final finished = _completedCount >= _totalJuz;

    final String subtitle;
    if (!_started) {
      subtitle = 'لم تبدأ ختمة بعد · اضغط لتبدأ ختمة جديدة';
    } else if (finished) {
      subtitle = 'أتممت الختمة، تقبل الله';
    } else {
      subtitle = '${arabicDigits(_completedCount)} من ${arabicDigits(_totalJuz)} جزء · '
          'متبقي ${arabicDigits(_remainingDays)} يوم من ${arabicDigits(_targetDays)}';
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _open,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  finished ? Icons.verified : Icons.menu_book,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ختمة القرآن',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_started && !finished) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor:
                              theme.colorScheme.primary.withOpacity(0.12),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_left,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
