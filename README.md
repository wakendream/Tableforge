# Tableforge

Tableforge is a generic turn-based tabletop game engine, with a Brass: Birmingham-style rules package built on top of it as the first game.

The first milestone focuses on a generic pure-Dart engine (`packages/game_core`), a Birmingham rules package built on that engine (`packages/brass_birmingham`), and a map-first Flutter shell. The initial playable target is one human player against the Mautoma solo automa.

## Packages

- `packages/game_core` — generic engine: `GameState`/`PlayerState`/`Zone`, `GameCommand`/`GameEvent`, `Rule`/`EventReducer`, `TurnStructure`/`EndCondition`, `GameEngine`, `Replayer`. Contains no Birmingham-specific concepts; its own tests use a minimal fake "counting game".
- `packages/brass_birmingham` — Birmingham rules implemented on top of `game_core`: seed map data, `BuildIndustryCommand`/`Rule`/`Reducer`, `BirminghamGame.newGame(seed)`.
- Root Flutter app — depends on both packages, renders the map-first shell.

## Current Status

- Generic engine framework in `game_core`, proven against a fake game.
- Birmingham rules (build-industry) ported to `brass_birmingham`.
- Deterministic two-player game setup via `BirminghamGame.newGame`.
- Minimal seed map.
- Map-first mobile UI shell.

## Development

Install Flutter, then run:

```bash
flutter pub get
flutter test
flutter analyze
```

Run engine tests directly:

```bash
cd packages/game_core
dart test
dart analyze
```

Run Birmingham rules tests directly:

```bash
cd packages/brass_birmingham
dart test
dart analyze
```

## Design Docs

- `docs/superpowers/specs/2026-07-09-industrial-birmingham-mobile-design.md`
- `docs/superpowers/plans/2026-07-09-tableforge-phase-1-foundation.md`
- `docs/superpowers/specs/2026-07-10-generic-tabletop-engine-design.md`
- `docs/superpowers/plans/2026-07-10-generic-tabletop-engine.md`
