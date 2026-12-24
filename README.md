# Siply — Flutter frontend

An editable, standalone Flutter/Dart frontend for the Siply hydration-tracking application. Based on the agreed Siply low-fidelity wireframes and user flow.

**No Firebase, Firestore, external API, real login, payments, or background notifications are implemented.** This is the UI teammate's deliverable, with local demo state and interactive workflows.

## Run on Windows (VS Code / Android Studio)

Prerequisites: current stable Flutter SDK (Dart 3.5 or later), Android SDK, emulator or Android phone with USB debugging. Add Flutter to PATH.

1. Extract the ZIP and open the **siply** directory — the one containing `pubspec.yaml`.
2. In a terminal inside that folder, run:

```sh
flutter doctor
dart tool/setup_android.dart
flutter pub get
dart format lib test tool/setup_android.dart
flutter analyze
flutter test
flutter run
```

The setup script generates the Android platform runner with your installed Flutter SDK, sets the app label, and installs the Siply launcher icon. It does not overwrite `lib/` or an existing native runner. It is necessary because this source archive does not contain the platform-specific generated Gradle wrapper.

If using a physical phone, check it with `flutter devices`. If Flutter reports an SDK licence issue, run `flutter doctor --android-licenses`. To build an APK after testing:

```sh
flutter build apk --release
```

APK location: `build/app/outputs/flutter-apk/app-release.apk`. The archive contains source code, not an already-built APK.

## Try the app

- On login, press **Continue as guest**. Alternatively enter a demo email and password (at least six characters), or try the simulated Google login. Never enter a real password.
- Complete the 8 onboarding steps, enter a manual hydration goal, and choose a free cup or tumbler.
- Add water, then watch the cup fill according to current-day consumption. Edit or delete records from Home or History.
- Use the Day / Week / Month history, calendar, progress summary, streak check-in and badges.
- Explore the campus locator with illustrative stations (not real GPS).
- Use the notification and settings icons from any signed-in page. Test reminder preference previews, fasting, language, privacy and premium.
- To demo Ramadan outside the real season, manually configure a test date range containing today in Settings → Fasting settings. The seasonal shortcut then appears. Dates/times are user-configured, not independently verified prayer times.
- Activate the **Premium preview** to unlock cup designs and custom colours; no payment occurs.
- Local data is persisted via SharedPreferences for UI testing. Passwords are never stored. Delete demo data in Privacy and security.

## Source code structure

| File | Responsibility |
|---|---|
| lib/main.dart | Entry point, global theme, locale and startup routing |
| lib/theme.dart | Shared pastel colour palette, typography and Material 3 controls |
| lib/widgets.dart | Reusable cards, headings, cups, chart, mascot |
| lib/localization.dart | English, BM and Chinese common interface labels |
| lib/models.dart | Profile and water-entry models, wake-time boundary, fasting/time helpers |
| lib/controller.dart | Local demo state, record CRUD and profile/preferences |
| lib/entry_pages.dart | Animated splash, login, register, reset, 8 onboarding stages, goal, cup and completion |
| lib/shell.dart | Main navigation, route stack, global settings/notification/seasonal controls |
| lib/dashboard_pages.dart | Home, add/edit/delete, history, streaks, locator and profile |
| lib/settings_pages.dart | Personal/account, goals, routine, reminder preview, notifications, language, cup, premium, fasting, privacy, about |
| test/ | Model and local-controller test cases |
| tool/setup_android.dart | Generates Android runner without overwriting UI code |

## Design tokens

- Soft lavender #CFC5F1 / #F0ECFC
- Pastel blue #A8D8EA / #EAF7FC
- Mint #C6E7DB / #E9F7F1
- White #FFFFFF
- Background #F7F6FC
- Accessible dark action #59448D
- Text #29263D

The splash, mascot, cup, chart and campus schematic are drawn with Flutter widgets and CustomPainter. No external images, temporary Figma URLs or asset downloads are needed for the preview.

## Status and handoff

See `docs/FRONTEND_HANDOFF.md` for mapping of features, limitations, and a manual UI validation checklist.

The Flutter SDK was not available in the generation environment, so this archive has not been compiled or run on an emulator. Run the commands above and share any actual compiler/runtime output if a fix is needed. Do not replace an existing FlutterFlow-generated project with this source without coordinating with the team. This is designed to be opened as a standalone Flutter project in VS Code.
