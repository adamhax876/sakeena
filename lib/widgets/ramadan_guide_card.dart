import 'package:flutter/material.dart';

import '../core/services/hijri_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/arabic_digits.dart';

/// Entry point to the Ramadan 1448 guide (dates, moon-sighting adjustment,
/// the last ten nights, Laylat al-Qadr and the Eid takbeer).
class RamadanGuideCard extends StatelessWidget {
  const RamadanGuideCard({super.key});

  @override
  Widget build(BuildContext context) {
    final hijri = HijriService.instance;
    final isRamadan = hijri.isRamadan;
    final day = hijri.ramadanDayNumber;

    final String subtitle;
    if (isRamadan) {
      subtitle = day >= 21
          ? 'العشر الأواخر — مواعيد ليالي القدر'
          : 'إمساكية الشهر وأدعية ليلة القدر';
    } else if (hijri.today.hMonth == 8) {
      subtitle =
          'باقي ${arabicDigits(hijri.daysUntilRamadan)} يوم — مواعيد الشهر وليلة القدر';
    } else {
      subtitle = 'مواعيد رمضان ١٤٤٨ وليلة القدر والعيد';
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).pushNamed('/ramadan1448'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.ramadanPrimary, Color(0xFF4527A0)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.nightlight_round,
                color: AppColors.ramadanSecondary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رمضان ١٤٤٨',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
