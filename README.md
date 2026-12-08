# سكينة (Sakeena)

تطبيق أندرويد مجاني لمواقيت الصلاة والأذان والأذكار. بلا إعلانات، بلا جمع بيانات، وبلا صلاحية إنترنت: كل شيء يُحسب داخل الجهاز.

A free Android prayer-times, adhan and azkar app. No ads, no data collection, and no internet permission at all: everything is computed on the device.

- سياسة الخصوصية / Privacy policy: https://adamhax876.github.io/sakeena/privacy.html

## Features
- Prayer times with a selectable calculation method (default: Egyptian General Authority), Shafi Asr, manual city when location is off
- Native Android adhan: alarms are scheduled 14 days ahead, saved natively and re-armed after reboot, app update and clock/timezone change
- 8 muezzins, morning Quran broadcast at 7:00, Ramadan mode (iftar cannon, Quran before Maghrib)
- Azkar, tasbeeh (count is saved), Qibla compass, Quran khatm planner, Hijri calendar with manual day adjustment
- Reminders: Kahf on Friday, Monday/Thursday fasting, white days, last third of the night
- Home-screen widget with the next prayer

## Phones that close the app on swipe (Realme / Oppo / Xiaomi / Vivo)
Open Settings > "الدقة والتشغيل" > "منع إغلاق الأذان عند سحب التطبيق", turn on auto-start, set battery to "no restrictions", and lock the app in Recents. Then use "جرّب الأذان بعد دقيقة" to test.

On Android 13 and newer the app asks for "Alarms & reminders" (المنبهات والتذكيرات). Without it the adhan still plays but may be a few minutes late, so allow it the first time the app asks.

## Audio credits
- `sabah_adhan.mp3`: "Call to prayer by Sabah Fakhry", Wikimedia Commons (public domain there): https://commons.wikimedia.org/wiki/File:Call_to_prayer_by_Sabah_Fakhry.mp3
- `aaqib_adhan.mp3`: "The Adhan - Muslim Call to Prayer - Aaqib Azeez", Wikimedia Commons, CC BY-SA 4.0: https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3
- The remaining recordings were added by the app owner; their sources are undocumented. A rights holder can write to adamelbadwy2004@gmail.com and the file will be removed.

The same credits are shown inside the app (Settings > عن التطبيق والحقوق).

## Build
```
flutter pub get
flutter build apk --release --target-platform android-arm,android-arm64
```

Audio lives once, in `android/app/src/main/res/raw`. Both the in-app player and the native alarm service read those files, so nothing is duplicated in `assets/`.

## Release signing
Release builds are signed with a real key when `android/key.properties` exists:

```
storeFile=sakeena-release.jks
storePassword=...
keyAlias=sakeena
keyPassword=...
```

CI restores the keystore from the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` (see `.github/workflows/release.yml`). Without `key.properties` a local build falls back to the debug key so `flutter run` keeps working.

Release certificate SHA-256: `D5:A4:32:AF:68:7B:EF:FA:1D:F2:39:9D:4F:1B:39:9C:A4:B9:1A:49:0A:13:14:AE:11:AF:ED:66:75:FB:DE:BC`. Losing the key means the app can never be updated on devices that installed it, so keep the backup.
