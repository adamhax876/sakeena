import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> with SingleTickerProviderStateMixin {
  int _count = 0;
  int _totalCount = 0;
  int _targetCount = 33;
  String _currentDhikr = 'سبحان الله';
  int _dhikrIndex = 0;

  final List<Map<String, dynamic>> _dhikrList = [
    {'text': 'سبحان الله', 'target': 33},
    {'text': 'الحمد لله', 'target': 33},
    {'text': 'الله أكبر', 'target': 34},
    {'text': 'لا إله إلا الله', 'target': 100},
    {'text': 'أستغفر الله', 'target': 100},
    {'text': 'لا حول ولا قوة إلا بالله', 'target': 100},
  ];

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final index = (prefs.getInt('tasbeeh_dhikr_index') ?? 0).clamp(0, _dhikrList.length - 1);
    if (!mounted) return;
    setState(() {
      _dhikrIndex = index;
      _currentDhikr = _dhikrList[index]['text'];
      _targetCount = _dhikrList[index]['target'];
      _count = prefs.getInt('tasbeeh_count') ?? 0;
      _totalCount = prefs.getInt('tasbeeh_total') ?? 0;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbeeh_count', _count);
    await prefs.setInt('tasbeeh_total', _totalCount);
    await prefs.setInt('tasbeeh_dhikr_index', _dhikrIndex);
  }

  void _increment() {
    HapticFeedback.lightImpact();
    _animationController.forward().then((_) => _animationController.reverse());
    
    setState(() {
      _count++;
      _totalCount++;
      
      if (_count >= _targetCount) {
        _showCompletionDialog();
      }
    });
    _save();
  }

  void _reset() {
    setState(() {
      _count = 0;
    });
    _save();
  }

  void _resetAll() {
    setState(() {
      _count = 0;
      _totalCount = 0;
    });
    _save();
  }

  void _nextDhikr() {
    setState(() {
      _dhikrIndex = (_dhikrIndex + 1) % _dhikrList.length;
      _currentDhikr = _dhikrList[_dhikrIndex]['text'];
      _targetCount = _dhikrList[_dhikrIndex]['target'];
      _count = 0;
    });
    _save();
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ما شاء الله! 🎉'),
        content: Text('أكملت $_targetCount ${_currentDhikr}'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _nextDhikr();
            },
            child: const Text('التالي'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _reset();
            },
            child: const Text('إعادة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _count / _targetCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('السبحة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetAll,
            tooltip: 'إعادة تعيين الكل',
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Scrolls when the content is taller than the screen (small
          // phones) and centres it when there is room, so the screen
          // never overflows a short screen.
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Dhikr Selector
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _dhikrList.asMap().entries.map((entry) {
                    final index = entry.key;
                    final dhikr = entry.value;
                    final isSelected = index == _dhikrIndex;
                    
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(dhikr['text']),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _dhikrIndex = index;
                            _currentDhikr = dhikr['text'];
                            _targetCount = dhikr['target'];
                            _count = 0;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ).animate().fadeIn(),

            const SizedBox(height: 40),

            // Current Dhikr
            Text(
              _currentDhikr,
              style: Theme.of(context).textTheme.displayMedium,
            ).animate().fadeIn(delay: 100.ms),

            const SizedBox(height: 24),

            // Progress Ring
            SizedBox(
              width: 250,
              height: 250,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background Circle
                  SizedBox(
                    width: 250,
                    height: 250,
                    child: CircularProgressIndicator(
                      value: 1,
                      strokeWidth: 12,
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    ),
                  ),
                  
                  // Progress Circle
                  SizedBox(
                    width: 250,
                    height: 250,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      color: Theme.of(context).colorScheme.primary,
                      strokeCap: StrokeCap.round,
                    ),
                  ),

                  // Tap Area
                  AnimatedBuilder(
                    animation: _scaleAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: child,
                      );
                    },
                    child: GestureDetector(
                      onTap: _increment,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context).colorScheme.primary.withOpacity(0.8),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$_count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 64,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'من $_targetCount',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 200.ms).scale(),

            const SizedBox(height: 40),

            // Total Count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.stars,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'المجموع: $_totalCount',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 300.ms),

            const SizedBox(height: 24),

            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.replay),
                  label: const Text('إعادة'),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _nextDhikr,
                  icon: const Icon(Icons.skip_next),
                  label: const Text('التالي'),
                ),
              ],
            ).animate().fadeIn(delay: 400.ms),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
