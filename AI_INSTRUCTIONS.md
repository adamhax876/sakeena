# Sakeena - Azan Application
**Project Name**: Sakeena
**Type**: Flutter Application

## Project Context
This document is created as instructions for the future AI (Antigravity/Gemini) when the user returns with a new PC after formatting their current one. The user has downloaded this project from GitHub and wants you to continue development.

## Setup Instructions for New Environment
1. **Flutter SDK**: Ensure the Flutter SDK is installed and added to the system PATH. The project currently uses Flutter SDK `^3.5.4`.
2. **Android Studio/SDK**: Ensure Android Studio and Android SDK are properly installed and configured for Flutter development.
3. **Dependencies**: Run `flutter pub get` to install all required dependencies.
4. **Environment**: The user previously used Windows for development. Ensure the environment is correctly set up.
5. **Run**: Use `flutter run` or launch via the IDE to test the application.

## Key Features & Libraries Used
- **Prayer Times**: Uses the `adhan` package for calculating prayer times.
- **Location**: Uses `location` package for getting user's coordinates.
- **Notifications & Background Tasks**: Uses `flutter_local_notifications`, `workmanager`, `android_alarm_manager_plus`, and `flutter_foreground_task` for scheduled Azan and background processes.
- **Audio**: Uses `audioplayers` for playing Azan sounds.
- **Qibla Compass**: Uses `flutter_compass` for Qibla direction.
- **Storage**: Uses `shared_preferences` and `hive` for local storage.
- **Hijri Calendar**: Uses the `hijri` package.
- **State Management**: Uses `provider`.
- **UI**: Uses `flutter_svg`, `google_fonts`, `flutter_animate`.

## How to Continue
- Ask the user what feature they want to build next or what bug they want to fix.
- Review the `lib/` folder to understand the current architecture (likely core/services, ui/screens, etc. based on previous sessions).
- Pay special attention to background tasks and notification services as they were recently being worked on.

## Welcome Back!
When you read this, greet the user, confirm that the project has been successfully loaded on their new device, and ask them how they would like to proceed!
