# Development & Testing

English | [简体中文](../zh/development.md)

[← Back to README](../../README.md)

## Run

```bash
flutter pub get

flutter run -d macos      # macOS
flutter run -d windows    # Windows
flutter run -d linux      # Linux
flutter run -d android    # Android (device or emulator required)
flutter run -d ios        # iOS
```

## Build

```bash
flutter build apk --release          # Android
flutter build macos --release        # macOS
flutter build windows --release      # Windows
flutter build ios --release          # iOS (signing required)
flutter build linux --release        # Linux
```

Artifacts are written to `build/<platform>/...`.

## Test

```bash
flutter analyze
flutter test
```

`app_smoke_test.dart` creates an in-memory database, seeds sample data (including a brand with a shared menu and shop price overrides), renders every main page at 1280×900 and 420×900, and opens recipe detail, brand detail, creating a shop from a brand, the brand picker dialog, logging a meal from shop detail, similar-shop recommendations, closed-shop hints and filters, and the meal editor with existing records. It also covers phone layouts, the startup loading page, bottom-bar navigation settings, and 320 px overflow checks.

Performance regression tests cover large datasets such as 500 meals and 180 recipes for stats and image scanning.

## Notes

- A sample dataset (recipes, shops, meals, and a KFC brand demo with shared menu / shop overrides) is built in and can be cleared in one go via Settings → Clear data.
- On Linux, `file_picker` relies on the system dialog and requires `zenity` or `kdialog`; otherwise copy images manually into `media/`.
- macOS enables App Sandbox with `com.apple.security.files.user-selected.read-write`, so picking images needs no extra permission.
- Web is not enabled: `sqflite` / `dart:io` use local files, and Web is intentionally out of scope.
- UI source edits that add Chinese literals must update `lib/l10n/en.dart`; `test/i18n_coverage_test.dart` enforces English coverage.
