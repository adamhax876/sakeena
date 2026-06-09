# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Flutter Foreground Task
-keep class com.pravera.flutter_foreground_task.** { *; }
-keep public class com.pravera.flutter_foreground_task.service.ForegroundService { *; }

# Android Alarm Manager
-keep class io.flutter.plugins.androidalarmmanager.** { *; }
-keep class dev.fluttercommunity.plus.androidalarmmanager.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# SharedPreferences
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# Location and sensors
-keep class com.google.android.gms.** { *; }
-keep class androidx.** { *; }

# Compass
-keep class com.hemanthraj.fluttercompass.** { *; }

# Audio players
-keep class xyz.luan.audioplayers.** { *; }

# Prevent R8 from stripping the callbacks
-keep class com.sakeena.sakeena.** { *; }

# Ignore missing class warnings
-dontwarn com.google.android.play.core.**
-dontwarn com.google.errorprone.**
-dontwarn javax.annotation.**
-dontwarn org.checkerframework.**

