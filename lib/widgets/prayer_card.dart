import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/services/settings_provider.dart';
import '../core/theme/theme_decorations.dart';

class PrayerCard extends StatelessWidget {
  final String prayerName;
  final DateTime? prayerTime;
  final Color color;
  final bool isNext;

  const PrayerCard({
    super.key,
    required this.prayerName,
    required this.prayerTime,
    required this.color,
    this.isNext = false,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat('hh:mm a', 'ar');
    final settings = context.watch<SettingsProvider>();
    final themeType = settings.selectedTheme;
    
    // Get theme-specific decoration
    final decoration = ThemeDecorations.getPrayerCardDecoration(themeType, color, isNext);
    
    return Container(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Prayer indicator dot with glow for next prayer
                Container(
                  width: isNext ? 12 : 8,
                  height: isNext ? 12 : 8,
                  decoration: BoxDecoration(
                    color: isNext ? color : color.withOpacity(0.7),
                    shape: BoxShape.circle,
                    boxShadow: isNext ? [
                      BoxShadow(
                        color: color.withOpacity(0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ] : null,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  prayerName,
                  style: TextStyle(
                    color: isNext ? color : null,
                    fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
                    fontSize: isNext ? 15 : 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  prayerTime != null ? timeFormat.format(prayerTime!) : '--:--',
                  style: TextStyle(
                    color: isNext 
                        ? color.withOpacity(0.8) 
                        : Theme.of(context).textTheme.bodyMedium?.color,
                    fontSize: 12,
                    fontWeight: isNext ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

