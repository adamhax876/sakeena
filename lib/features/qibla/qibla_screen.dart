import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/services/prayer_time_service.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with TickerProviderStateMixin {
  double? _heading;
  double? _qiblaDirection;
  late AnimationController _pulseController;
  late AnimationController _glowController;
  bool _hasVibrated = false;

  @override
  void initState() {
    super.initState();
    _qiblaDirection = PrayerTimeService.instance.qiblaDirection;
    _listenToCompass();
    
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    _pulseController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  StreamSubscription<CompassEvent>? _compassSub;

  void _listenToCompass() {
    // A screenshot build can pin the heading; without a magnetometer the compass
    // would otherwise sit on "loading" forever in a headless browser.
    final seeded = PrayerTimeService.seedHeading;
    if (seeded != null) {
      _heading = seeded;
      return;
    }
    _compassSub = FlutterCompass.events?.listen((event) {
      if (!mounted) return;
      setState(() {
        _heading = event.heading;
      });
      _maybeVibrate(event.heading);
    });
  }

  /// Haptic feedback belongs to a heading change, not to a rebuild: doing it in
  /// build() fired on every repaint and could throw on phones with no vibrator.
  void _maybeVibrate(double? heading) {
    final qibla = _qiblaDirection ?? PrayerTimeService.instance.qiblaDirection;
    if (heading == null || qibla == null) return;
    var angle = qibla - heading;
    if (angle < 0) angle += 360;
    if (angle > 180) angle -= 360;
    final offset = angle.abs();
    try {
      if (offset < 5 && !_hasVibrated) {
        Vibration.vibrate(duration: 500, amplitude: 255);
        _hasVibrated = true;
      } else if (offset < 15 && !_hasVibrated) {
        Vibration.vibrate(duration: 200, amplitude: 128);
        _hasVibrated = true;
      } else if (offset >= 15) {
        _hasVibrated = false;
      }
    } catch (_) {
      // No vibrator, or vibration not permitted: nothing to do.
    }
  }

  double? _calculateQiblaAngle() {
    if (_heading == null || _qiblaDirection == null) return null;
    double angle = _qiblaDirection! - _heading!;
    if (angle < 0) angle += 360;
    if (angle > 180) angle -= 360;
    return angle;
  }

  @override
  Widget build(BuildContext context) {
    // Prayer times may finish loading after this screen opens; pick the bearing
    // up here so the marker is not lost for the whole session.
    _qiblaDirection ??= PrayerTimeService.instance.qiblaDirection;
    final qiblaAngle = _calculateQiblaAngle();
    final isAccurate = qiblaAngle != null && qiblaAngle.abs() < 5;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0D1B2A),
              const Color(0xFF1B263B),
              const Color(0xFF415A77),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'اتجاه القبلة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: -0.3),
              
              const SizedBox(height: 16),
              
              // Location
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on, color: Color(0xFFD4AF37), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      PrayerTimeService.instance.locationName,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms),
              
              const Spacer(),
              
              // Main Compass
              SizedBox(
                width: 320,
                height: 320,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer glow ring
                    AnimatedBuilder(
                      animation: _glowController,
                      builder: (context, child) {
                        return Container(
                          width: 320,
                          height: 320,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (isAccurate ? Colors.green : const Color(0xFFD4AF37))
                                    .withOpacity(0.3 + _glowController.value * 0.2),
                                blurRadius: 30,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    
                    // Outer decorative ring
                    Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 2,
                        ),
                      ),
                    ),
                    
                    // Direction marks
                    ...List.generate(72, (index) {
                      final angle = index * 5.0;
                      final isMajor = index % 18 == 0;
                      final isMinor = index % 9 == 0;
                      return Transform.rotate(
                        angle: angle * (math.pi / 180),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: isMajor ? 3 : (isMinor ? 2 : 1),
                            height: isMajor ? 20 : (isMinor ? 15 : 10),
                            margin: const EdgeInsets.only(top: 15),
                            decoration: BoxDecoration(
                              color: isMajor 
                                  ? const Color(0xFFD4AF37)
                                  : Colors.white.withOpacity(isMinor ? 0.5 : 0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      );
                    }),
                    
                    // Compass background
                    Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF1B263B),
                            const Color(0xFF0D1B2A),
                          ],
                        ),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withOpacity(0.5),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.5),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                    ),
                    
                    // Direction labels
                    ...['شمال', 'شرق', 'جنوب', 'غرب'].asMap().entries.map((entry) {
                      final index = entry.key;
                      final label = entry.value;
                      final angle = index * 90.0;
                      return Transform.rotate(
                        angle: angle * (math.pi / 180),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 45),
                            child: Transform.rotate(
                              angle: -angle * (math.pi / 180),
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: index == 0 
                                      ? const Color(0xFFD4AF37)
                                      : Colors.white70,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    
                    // Rotating compass needle with Qibla
                    if (_heading != null)
                      Transform.rotate(
                        angle: ((_heading ?? 0) * (math.pi / 180) * -1),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Qibla direction indicator
                            if (_qiblaDirection != null)
                              Transform.rotate(
                                angle: _qiblaDirection! * (math.pi / 180),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Kaaba icon container
                                    Container(
                                      width: 50,
                                      height: 50,
                                      margin: const EdgeInsets.only(bottom: 60),
                                      decoration: BoxDecoration(
                                        color: isAccurate 
                                            ? Colors.green.withOpacity(0.2)
                                            : const Color(0xFFD4AF37).withOpacity(0.2),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isAccurate 
                                              ? Colors.green 
                                              : const Color(0xFFD4AF37),
                                          width: 2,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.location_on,
                                        color: isAccurate 
                                            ? Colors.green 
                                            : const Color(0xFFD4AF37),
                                        size: 28,
                                      ),
                                    ),
                                    // Qibla needle
                                    Container(
                                      width: 4,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            isAccurate ? Colors.green : const Color(0xFFD4AF37),
                                            (isAccurate ? Colors.green : const Color(0xFFD4AF37))
                                                .withOpacity(0.3),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    
                    // Center piece
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Container(
                          width: 60 + (_pulseController.value * 5),
                          height: 60 + (_pulseController.value * 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFD4AF37),
                                const Color(0xFF9F8000),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFD4AF37).withOpacity(0.5),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Text(
                              '🕋',
                              style: TextStyle(fontSize: 28),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // Loading indicator
                    if (_heading == null)
                      Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withOpacity(0.7),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              color: Color(0xFFD4AF37),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'جاري تحميل البوصلة...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms).scale(),
              
              const SizedBox(height: 40),
              
              // Accuracy Status
              if (qiblaAngle != null)
                _buildAccuracyStatus(qiblaAngle, isAccurate),
              
              const Spacer(),
              
              // Info Card
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4AF37).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        color: Color(0xFFD4AF37),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'تأكد من إبعاد الهاتف عن المعادن والأجهزة الإلكترونية',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.3),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccuracyStatus(double angle, bool isAccurate) {
    final isClose = angle.abs() < 15;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: isAccurate 
            ? Colors.green.withOpacity(0.2)
            : isClose
                ? Colors.orange.withOpacity(0.2)
                : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isAccurate 
              ? Colors.green
              : isClose
                  ? Colors.orange
                  : Colors.white30,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAccurate
                ? Icons.check_circle
                : isClose
                    ? Icons.near_me
                    : Icons.arrow_forward,
            color: isAccurate
                ? Colors.green
                : isClose
                    ? Colors.orange
                    : Colors.white,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            isAccurate
                ? 'أنت تواجه القبلة ✓'
                : isClose
                    ? 'قريب من القبلة...'
                    : 'أدر الهاتف نحو ${angle > 0 ? "اليمين" : "اليسار"}',
            style: TextStyle(
              color: isAccurate
                  ? Colors.green
                  : isClose
                      ? Colors.orange
                      : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms);
  }
}
