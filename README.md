# سكينة (Sakeena)

Flutter prayer-times and adhan app (Android first).

## Features
- Prayer times with selectable calculation method (default: Egyptian General Authority), Shafi Asr
- Native Android adhan: alarms are scheduled 14 days ahead, saved natively and re-armed after reboot, app update and clock/timezone change
- 7 muezzins, morning Quran broadcast at 7:00, Ramadan mode (iftar cannon, Quran before Maghrib)
- Azkar, tasbeeh (count is saved), Qibla compass, Quran khatm planner, Hijri calendar with manual day adjustment
- Reminders: Kahf on Friday, Monday/Thursday fasting, white days, last third of the night

## Phones that close the app on swipe (Realme / Oppo / Xiaomi / Vivo)
Open Settings > "الدقة والتشغيل" > "منع إغلاق الأذان عند سحب التطبيق", turn on auto-start, set battery to "no restrictions", and lock the app in Recents. Then use "جرّب الأذان بعد دقيقة" to test.

## Audio credits
- `sabah_adhan.mp3`: "Call to prayer by Sabah Fakhry", Wikimedia Commons (marked public domain there): https://commons.wikimedia.org/wiki/File:Call_to_prayer_by_Sabah_Fakhry.mp3
- `aaqib_adhan.mp3`: "The Adhan - Muslim Call to Prayer - Aaqib Azeez", Wikimedia Commons, CC BY-SA 4.0: https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3

## Build
`flutter pub get` then `flutter run` (or `flutter build apk --release`). Release builds are still signed with the debug key; create your own keystore before publishing.


