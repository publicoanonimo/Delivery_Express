# Agent Instructions

## Project

- This is Proyco, a Flutter/Dart client for Correos de Bolivia. App source is under `lib/`.
- No Thunder feature, package, or concept was found in the current source or docs. If a task refers to Thunder, ask for the intended feature or location before making Thunder-specific changes.
- Read [movimientos.md](movimientos.md) for the architecture and data-flow overview. Treat implementation as authoritative where the document may be stale.
- The README documents environment setup and release commands: [README.md](README.md).

## Code Boundaries

- Keep screens focused on presentation. Follow the established flow: screen -> Riverpod provider/notifier -> repository -> API service/backend.
- Put backend access behind repository interfaces and their implementations; do not make HTTP calls directly from screens.
- Reuse the existing models, providers, services, theme, and shared widgets instead of creating parallel implementations.
- Check current call sites before changing shared models or repository contracts.

## Verification

- After dependency or source changes, run `flutter pub get` if needed and `flutter analyze`.
- Run focused tests with `flutter test`; add or update tests alongside behavior changes. The repository currently has no Dart test files.
- Run locally with `flutter run --dart-define=APP_ENV=development`. Production Android builds use `flutter build appbundle --release --dart-define=APP_ENV=production`.
- Production builds require a configured production API URL. Never add private credentials or tokens to `.env`; Flutter assets are extractable from the app.

## Maintenance

- Keep changes scoped to the requested feature and preserve unrelated worktree changes.
- Update existing project documentation when a code change makes it inaccurate; avoid duplicating the architecture details already in `movimientos.md`.
