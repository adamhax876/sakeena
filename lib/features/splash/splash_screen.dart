import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/capture_flags.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;
  
  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Navigate after 5 seconds
    Timer(const Duration(seconds: 5), widget.onComplete);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D4F3C), // Deep Islamic green
              Color(0xFF003328), // Dark teal
              Color(0xFF001F1A), // Almost black green
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              
              // App Icon/Logo
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.1),
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withOpacity(0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD4AF37).withOpacity(0.2),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/sakkena.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.mosque,
                      size: 70,
                      color: Color(0xFFD4AF37),
                    ),
                  ),
                ),
              ).animate()
                .fadeIn(duration: CaptureFlags.entry)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1, 1),
                  duration: CaptureFlags.entry,
                ),
              
              const SizedBox(height: 30),
              
              // App Name
              const Text(
                'سكينة',
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 4,
                  shadows: [
                    Shadow(
                      color: Color(0xFFD4AF37),
                      blurRadius: 20,
                    ),
                  ],
                ),
              ).animate()
                .fadeIn(delay: CaptureFlags.entryDelay, duration: CaptureFlags.entry)
                .slideY(begin: 0.3, end: 0, duration: CaptureFlags.entry),
              
              const SizedBox(height: 50),
              
              // Bismillah
              Text(
                'بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيمِ',
                style: TextStyle(
                  fontSize: 22,
                  color: const Color(0xFFD4AF37),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ).animate()
                .fadeIn(delay: 600.ms, duration: 600.ms),
              
              const SizedBox(height: 20),
              
              // Quran Verse
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Text(
                  'هُوَ الَّذِي أَنزَلَ السَّكِينَةَ فِي قُلُوبِ الْمُؤْمِنِينَ\nلِيَزْدَادُوا إِيمَانًا مَّعَ إِيمَانِهِمْ',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white.withOpacity(0.9),
                    height: 1.8,
                  ),
                  textAlign: TextAlign.center,
                ),
              ).animate()
                .fadeIn(delay: 900.ms, duration: 800.ms),
              
              const SizedBox(height: 15),
              
              // Surah name
              Text(
                '﴿ سورة الفتح - آية ٤ ﴾',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.6),
                ),
              ).animate()
                .fadeIn(delay: 1200.ms, duration: 600.ms),
              
              const Spacer(flex: 3),
              
              // Loading indicator
              SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    const Color(0xFFD4AF37).withOpacity(0.7),
                  ),
                ),
              ).animate()
                .fadeIn(delay: 1500.ms, duration: 400.ms),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
