# V35 – Modular Architecture

- Split the former monolithic `lib/main.dart` into feature-oriented Dart part files under `lib/src/`.
- `main.dart` now contains the original imports, part declarations, and application bootstrap.
- Used Dart `part` / `part of` so existing private identifiers, state classes, and cross-screen references remain in the same Dart library. This minimizes behavior changes during the structural refactor.
- No screen, feature, model, service behavior, database schema, or dependency was intentionally changed in this refactor.

## Important

This is a structural refactor only. Flutter/Dart SDK is not available in the preparation environment, so `flutter analyze` and release build have not been run. Run `flutter analyze` and `flutter build appbundle --release` in CI before publishing.
