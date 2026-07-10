# Tableforge

Tableforge is a Flutter mobile board game simulator for an industrial city-building game inspired by Brass: Birmingham.

The first milestone focuses on a pure Dart rules core and a map-first Flutter shell. The initial playable target is one human player against the Mautoma solo automa.

## Current Status

Phase 1 foundation:

- Flutter app shell.
- Pure Dart `game_core` package.
- Deterministic two-player game setup.
- Minimal seed map.
- First command/event path for building an industry.
- Map-first mobile UI shell.

## Development

Install Flutter, then run:

```bash
flutter pub get
flutter test
flutter analyze
```

Run core tests directly:

```bash
cd packages/game_core
dart test
dart analyze
```

## Design Docs

- `docs/superpowers/specs/2026-07-09-industrial-birmingham-mobile-design.md`
- `docs/superpowers/plans/2026-07-09-tableforge-phase-1-foundation.md`
