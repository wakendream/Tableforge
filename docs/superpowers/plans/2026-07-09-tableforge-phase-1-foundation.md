# Tableforge Phase 1 Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the initial Flutter/Dart project foundation with a testable pure Dart rules core, seed map data, deterministic game setup, and a minimal map-first mobile UI shell.

**Architecture:** Use a Flutter application with a separate pure Dart `game_core` package under `packages/game_core`. The Flutter UI depends on `game_core`, but `game_core` has no Flutter, file system, or network dependencies. State changes are introduced through typed commands and structured events from the start, so later Mautoma, persistence, and LAN play can reuse the same path.

**Tech Stack:** Flutter stable, Dart, `flutter_test`, Dart `test`, immutable-style value objects using plain Dart classes for Phase 1, JSON-free static seed data in Dart const/list literals.

---

## Scope

This plan implements only Phase 1 from the design spec:

- Create the Flutter repository structure.
- Create a pure Dart `game_core` package.
- Add foundational domain types for era, players, map nodes, industry slots, commands, events, and game state.
- Add a deterministic new-game factory for a minimal Birmingham-inspired seed map.
- Add a first command path: build an industry in a city slot.
- Add a minimal Flutter shell that renders a map-first home screen and reads state from `game_core`.

It does not implement full Brass: Birmingham rules, Mautoma, persistence, networking, resource markets, scoring, or card decks. Those receive separate plans after this foundation is merged.

## File Structure

Create or modify these files:

- `pubspec.yaml` — Flutter app package metadata and local dependency on `packages/game_core`.
- `analysis_options.yaml` — Dart/Flutter lint baseline.
- `lib/main.dart` — Flutter app entry point.
- `lib/app/tableforge_app.dart` — app-level Material shell.
- `lib/features/game/game_screen.dart` — minimal map-first game screen.
- `lib/features/game/widgets/map_board.dart` — simple visual map board widget.
- `test/widget_test.dart` — Flutter widget smoke test.
- `packages/game_core/pubspec.yaml` — pure Dart package metadata.
- `packages/game_core/lib/game_core.dart` — barrel export file.
- `packages/game_core/lib/src/domain/enums.dart` — domain enums.
- `packages/game_core/lib/src/domain/player.dart` — player model.
- `packages/game_core/lib/src/domain/map.dart` — map nodes, slots, links, and board state.
- `packages/game_core/lib/src/domain/game_state.dart` — root game state.
- `packages/game_core/lib/src/domain/events.dart` — structured events.
- `packages/game_core/lib/src/domain/commands.dart` — command definitions.
- `packages/game_core/lib/src/data/seed_map.dart` — minimal seed map data.
- `packages/game_core/lib/src/engine/new_game.dart` — deterministic setup factory.
- `packages/game_core/lib/src/engine/game_engine.dart` — command validation/application entry point.
- `packages/game_core/test/new_game_test.dart` — tests for setup.
- `packages/game_core/test/build_industry_test.dart` — tests for first command path.

## Prerequisites

Before executing tasks, install Flutter and verify the toolchain:

```bash
flutter --version
flutter doctor
```

Expected: `flutter --version` prints a Flutter stable version. `flutter doctor` may still warn about Android Studio or Xcode; Phase 1 unit tests can proceed once Flutter and Dart commands exist.

## Task 1: Create Flutter App Skeleton

**Files:**
- Create: `pubspec.yaml`
- Create: `analysis_options.yaml`
- Create: `lib/main.dart`
- Create: `lib/app/tableforge_app.dart`
- Create: `test/widget_test.dart`

- [ ] **Step 1: Generate a fresh Flutter app skeleton in the repository root**

Run from repository root:

```bash
cd /Users/mengxiangfu/Tableforge
flutter create --platforms=ios,android .
```

Expected: Flutter creates `lib/main.dart`, platform directories, `pubspec.yaml`, and `test/widget_test.dart`. If it asks about overwriting `README.md` or existing files, answer no for files you want to keep; the repository currently contains only `LICENSE` and docs.

- [ ] **Step 2: Replace `pubspec.yaml` with app metadata and local package dependency**

Write `pubspec.yaml`:

```yaml
name: tableforge
description: A mobile board game simulator for industrial city building.
publish_to: "none"
version: 0.1.0+1

environment:
  sdk: ">=3.4.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter
  game_core:
    path: packages/game_core

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 3: Replace `analysis_options.yaml` with lint baseline**

Write `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    prefer_single_quotes: true
    sort_child_properties_last: false
```

- [ ] **Step 4: Replace `lib/main.dart` with a small entry point**

Write `lib/main.dart`:

```dart
import 'package:flutter/material.dart';

import 'app/tableforge_app.dart';

void main() {
  runApp(const TableforgeApp());
}
```

- [ ] **Step 5: Create the app shell**

Write `lib/app/tableforge_app.dart`:

```dart
import 'package:flutter/material.dart';

import '../features/game/game_screen.dart';

class TableforgeApp extends StatelessWidget {
  const TableforgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tableforge',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F5D50)),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}
```

- [ ] **Step 6: Replace the default widget test with an app smoke test**

Write `test/widget_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tableforge/app/tableforge_app.dart';

void main() {
  testWidgets('renders the Tableforge app shell', (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    expect(find.text('Tableforge'), findsOneWidget);
    expect(find.text('Canal Era'), findsOneWidget);
  });
}
```

- [ ] **Step 7: Run dependency resolution and observe expected temporary failure**

Run:

```bash
flutter pub get
```

Expected: FAIL because `packages/game_core/pubspec.yaml` does not exist yet. Continue to Task 2.

## Task 2: Create Pure Dart `game_core` Package

**Files:**
- Create: `packages/game_core/pubspec.yaml`
- Create: `packages/game_core/lib/game_core.dart`
- Create: `packages/game_core/lib/src/domain/enums.dart`
- Create: `packages/game_core/test/new_game_test.dart`

- [ ] **Step 1: Create package directories**

Run:

```bash
mkdir -p packages/game_core/lib/src/domain packages/game_core/lib/src/data packages/game_core/lib/src/engine packages/game_core/test
```

Expected: directories exist.

- [ ] **Step 2: Write pure Dart package metadata**

Write `packages/game_core/pubspec.yaml`:

```yaml
name: game_core
description: Pure Dart rules engine for Tableforge.
version: 0.1.0
publish_to: "none"

environment:
  sdk: ">=3.4.0 <4.0.0"

dev_dependencies:
  lints: ^4.0.0
  test: ^1.25.0
```

- [ ] **Step 3: Write a failing setup test referencing exported core APIs**

Write `packages/game_core/test/new_game_test.dart`:

```dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('creates a deterministic two-player canal era game', () {
    final state = NewGame.create(seed: 42);

    expect(state.era, Era.canal);
    expect(state.players, hasLength(2));
    expect(state.currentPlayerId, 'human');
    expect(state.board.cities, hasLength(3));
    expect(state.events, isEmpty);
  });
}
```

- [ ] **Step 4: Run the package test to verify it fails**

Run:

```bash
cd /Users/mengxiangfu/Tableforge/packages/game_core
dart test test/new_game_test.dart
```

Expected: FAIL with errors that `game_core.dart`, `NewGame`, `Era`, and state types are missing.

- [ ] **Step 5: Add domain enums**

Write `packages/game_core/lib/src/domain/enums.dart`:

```dart
enum Era {
  canal,
  rail,
}

enum PlayerKind {
  human,
  mautoma,
}

enum IndustryType {
  cottonMill,
  brewery,
  coalMine,
  ironWorks,
  manufacturer,
  pottery,
}

enum CommandResultStatus {
  applied,
  rejected,
}
```

- [ ] **Step 6: Add barrel export file**

Write `packages/game_core/lib/game_core.dart`:

```dart
export 'src/domain/enums.dart';
export 'src/domain/events.dart';
export 'src/domain/commands.dart';
export 'src/domain/game_state.dart';
export 'src/domain/map.dart';
export 'src/domain/player.dart';
export 'src/engine/game_engine.dart';
export 'src/engine/new_game.dart';
```

- [ ] **Step 7: Run the test again to confirm the next missing files**

Run:

```bash
cd /Users/mengxiangfu/Tableforge/packages/game_core
dart test test/new_game_test.dart
```

Expected: FAIL with missing exported files such as `events.dart`, `commands.dart`, `game_state.dart`, `map.dart`, `player.dart`, `game_engine.dart`, and `new_game.dart`.

## Task 3: Add Core Domain Models and New Game Setup

**Files:**
- Create: `packages/game_core/lib/src/domain/player.dart`
- Create: `packages/game_core/lib/src/domain/map.dart`
- Create: `packages/game_core/lib/src/domain/events.dart`
- Create: `packages/game_core/lib/src/domain/commands.dart`
- Create: `packages/game_core/lib/src/domain/game_state.dart`
- Create: `packages/game_core/lib/src/data/seed_map.dart`
- Create: `packages/game_core/lib/src/engine/new_game.dart`
- Create: `packages/game_core/lib/src/engine/game_engine.dart`
- Test: `packages/game_core/test/new_game_test.dart`

- [ ] **Step 1: Add player model**

Write `packages/game_core/lib/src/domain/player.dart`:

```dart
import 'enums.dart';

class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.kind,
    required this.money,
    required this.income,
    required this.score,
  });

  final String id;
  final String name;
  final PlayerKind kind;
  final int money;
  final int income;
  final int score;

  PlayerState copyWith({
    String? id,
    String? name,
    PlayerKind? kind,
    int? money,
    int? income,
    int? score,
  }) {
    return PlayerState(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      money: money ?? this.money,
      income: income ?? this.income,
      score: score ?? this.score,
    );
  }
}
```

- [ ] **Step 2: Add map model**

Write `packages/game_core/lib/src/domain/map.dart`:

```dart
import 'enums.dart';

class BoardPoint {
  const BoardPoint({required this.x, required this.y});

  final double x;
  final double y;
}

class IndustrySlot {
  const IndustrySlot({
    required this.id,
    required this.allowedIndustries,
    this.occupyingPlayerId,
    this.industryType,
  });

  final String id;
  final List<IndustryType> allowedIndustries;
  final String? occupyingPlayerId;
  final IndustryType? industryType;

  bool get isEmpty => occupyingPlayerId == null;

  IndustrySlot copyWith({
    String? occupyingPlayerId,
    IndustryType? industryType,
  }) {
    return IndustrySlot(
      id: id,
      allowedIndustries: allowedIndustries,
      occupyingPlayerId: occupyingPlayerId ?? this.occupyingPlayerId,
      industryType: industryType ?? this.industryType,
    );
  }
}

class City {
  const City({
    required this.id,
    required this.name,
    required this.position,
    required this.slots,
  });

  final String id;
  final String name;
  final BoardPoint position;
  final List<IndustrySlot> slots;

  City copyWith({List<IndustrySlot>? slots}) {
    return City(
      id: id,
      name: name,
      position: position,
      slots: slots ?? this.slots,
    );
  }
}

class BoardLink {
  const BoardLink({
    required this.id,
    required this.fromCityId,
    required this.toCityId,
  });

  final String id;
  final String fromCityId;
  final String toCityId;
}

class BoardState {
  const BoardState({
    required this.cities,
    required this.links,
  });

  final List<City> cities;
  final List<BoardLink> links;

  City cityById(String cityId) {
    return cities.firstWhere((city) => city.id == cityId);
  }

  BoardState replaceCity(City updatedCity) {
    return BoardState(
      cities: [
        for (final city in cities)
          if (city.id == updatedCity.id) updatedCity else city,
      ],
      links: links,
    );
  }
}
```

- [ ] **Step 3: Add structured event model**

Write `packages/game_core/lib/src/domain/events.dart`:

```dart
import 'enums.dart';

sealed class GameEvent {
  const GameEvent({required this.sequence});

  final int sequence;
}

class GameCreatedEvent extends GameEvent {
  const GameCreatedEvent({required super.sequence, required this.seed});

  final int seed;
}

class IndustryBuiltEvent extends GameEvent {
  const IndustryBuiltEvent({
    required super.sequence,
    required this.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  final String playerId;
  final String cityId;
  final String slotId;
  final IndustryType industryType;
}

class CommandRejectedEvent extends GameEvent {
  const CommandRejectedEvent({
    required super.sequence,
    required this.reason,
  });

  final String reason;
}
```

- [ ] **Step 4: Add command model and result model**

Write `packages/game_core/lib/src/domain/commands.dart`:

```dart
import 'enums.dart';
import 'events.dart';
import 'game_state.dart';

sealed class GameCommand {
  const GameCommand({required this.playerId});

  final String playerId;
}

class BuildIndustryCommand extends GameCommand {
  const BuildIndustryCommand({
    required super.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  final String cityId;
  final String slotId;
  final IndustryType industryType;
}

class CommandResult {
  const CommandResult({
    required this.status,
    required this.state,
    required this.events,
    this.rejectionReason,
  });

  final CommandResultStatus status;
  final GameState state;
  final List<GameEvent> events;
  final String? rejectionReason;

  bool get isApplied => status == CommandResultStatus.applied;
}
```

- [ ] **Step 5: Add root game state**

Write `packages/game_core/lib/src/domain/game_state.dart`:

```dart
import 'enums.dart';
import 'events.dart';
import 'map.dart';
import 'player.dart';

class GameState {
  const GameState({
    required this.seed,
    required this.era,
    required this.currentPlayerId,
    required this.players,
    required this.board,
    required this.events,
    required this.nextEventSequence,
  });

  final int seed;
  final Era era;
  final String currentPlayerId;
  final List<PlayerState> players;
  final BoardState board;
  final List<GameEvent> events;
  final int nextEventSequence;

  PlayerState playerById(String playerId) {
    return players.firstWhere((player) => player.id == playerId);
  }

  GameState copyWith({
    Era? era,
    String? currentPlayerId,
    List<PlayerState>? players,
    BoardState? board,
    List<GameEvent>? events,
    int? nextEventSequence,
  }) {
    return GameState(
      seed: seed,
      era: era ?? this.era,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      players: players ?? this.players,
      board: board ?? this.board,
      events: events ?? this.events,
      nextEventSequence: nextEventSequence ?? this.nextEventSequence,
    );
  }
}
```

- [ ] **Step 6: Add minimal seed map data**

Write `packages/game_core/lib/src/data/seed_map.dart`:

```dart
import '../domain/enums.dart';
import '../domain/map.dart';

class SeedMap {
  static const board = BoardState(
    cities: [
      City(
        id: 'birmingham',
        name: 'Birmingham',
        position: BoardPoint(x: 0.50, y: 0.52),
        slots: [
          IndustrySlot(
            id: 'birmingham-slot-1',
            allowedIndustries: [IndustryType.manufacturer, IndustryType.ironWorks],
          ),
          IndustrySlot(
            id: 'birmingham-slot-2',
            allowedIndustries: [IndustryType.brewery, IndustryType.cottonMill],
          ),
        ],
      ),
      City(
        id: 'wolverhampton',
        name: 'Wolverhampton',
        position: BoardPoint(x: 0.30, y: 0.34),
        slots: [
          IndustrySlot(
            id: 'wolverhampton-slot-1',
            allowedIndustries: [IndustryType.coalMine, IndustryType.ironWorks],
          ),
        ],
      ),
      City(
        id: 'coventry',
        name: 'Coventry',
        position: BoardPoint(x: 0.70, y: 0.70),
        slots: [
          IndustrySlot(
            id: 'coventry-slot-1',
            allowedIndustries: [IndustryType.manufacturer, IndustryType.pottery],
          ),
        ],
      ),
    ],
    links: [
      BoardLink(
        id: 'birmingham-wolverhampton',
        fromCityId: 'birmingham',
        toCityId: 'wolverhampton',
      ),
      BoardLink(
        id: 'birmingham-coventry',
        fromCityId: 'birmingham',
        toCityId: 'coventry',
      ),
    ],
  );
}
```

- [ ] **Step 7: Add deterministic new-game factory**

Write `packages/game_core/lib/src/engine/new_game.dart`:

```dart
import '../data/seed_map.dart';
import '../domain/enums.dart';
import '../domain/game_state.dart';
import '../domain/player.dart';

class NewGame {
  const NewGame._();

  static GameState create({required int seed}) {
    return GameState(
      seed: seed,
      era: Era.canal,
      currentPlayerId: 'human',
      players: const [
        PlayerState(
          id: 'human',
          name: 'Human Player',
          kind: PlayerKind.human,
          money: 17,
          income: 10,
          score: 0,
        ),
        PlayerState(
          id: 'mautoma',
          name: 'Mautoma',
          kind: PlayerKind.mautoma,
          money: 0,
          income: 0,
          score: 0,
        ),
      ],
      board: SeedMap.board,
      events: const [],
      nextEventSequence: 1,
    );
  }
}
```

- [ ] **Step 8: Add placeholder game engine with unsupported command rejection**

Write `packages/game_core/lib/src/engine/game_engine.dart`:

```dart
import '../domain/commands.dart';
import '../domain/enums.dart';
import '../domain/events.dart';
import '../domain/game_state.dart';

class GameEngine {
  const GameEngine();

  CommandResult apply(GameState state, GameCommand command) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: 'Unsupported command: ${command.runtimeType}',
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: state.copyWith(
        events: [...state.events, event],
        nextEventSequence: state.nextEventSequence + 1,
      ),
      events: [event],
      rejectionReason: event.reason,
    );
  }
}
```

- [ ] **Step 9: Run new-game test**

Run:

```bash
cd /Users/mengxiangfu/Tableforge/packages/game_core
dart test test/new_game_test.dart
```

Expected: PASS.

- [ ] **Step 10: Commit Task 2 and Task 3 together**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git add packages/game_core pubspec.yaml analysis_options.yaml lib test
git commit -m "feat: add Flutter app and game core foundation"
```

Expected: commit succeeds.

## Task 4: Implement First Build Industry Command with TDD

**Files:**
- Modify: `packages/game_core/lib/src/engine/game_engine.dart`
- Test: `packages/game_core/test/build_industry_test.dart`

- [ ] **Step 1: Write failing tests for build industry command**

Write `packages/game_core/test/build_industry_test.dart`:

```dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('builds an allowed industry into an empty city slot', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isTrue);
    expect(result.rejectionReason, isNull);

    final city = result.state.board.cityById('birmingham');
    final slot = city.slots.firstWhere((slot) => slot.id == 'birmingham-slot-1');
    expect(slot.occupyingPlayerId, 'human');
    expect(slot.industryType, IndustryType.manufacturer);

    expect(result.events, hasLength(1));
    expect(result.events.single, isA<IndustryBuiltEvent>());
  });

  test('rejects building an industry that the slot does not allow', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.brewery,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Slot birmingham-slot-1 does not allow brewery.');
    expect(result.state.board.cityById('birmingham').slots.first.occupyingPlayerId, isNull);
  });

  test('rejects building into an occupied slot', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

    final first = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    final second = engine.apply(
      first.state,
      const BuildIndustryCommand(
        playerId: 'mautoma',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.ironWorks,
      ),
    );

    expect(second.isApplied, isFalse);
    expect(second.rejectionReason, 'Slot birmingham-slot-1 is already occupied.');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run:

```bash
cd /Users/mengxiangfu/Tableforge/packages/game_core
dart test test/build_industry_test.dart
```

Expected: FAIL because `GameEngine.apply` rejects all commands.

- [ ] **Step 3: Implement build command handling**

Replace `packages/game_core/lib/src/engine/game_engine.dart` with:

```dart
import '../domain/commands.dart';
import '../domain/enums.dart';
import '../domain/events.dart';
import '../domain/game_state.dart';
import '../domain/map.dart';

class GameEngine {
  const GameEngine();

  CommandResult apply(GameState state, GameCommand command) {
    return switch (command) {
      BuildIndustryCommand() => _buildIndustry(state, command),
    };
  }

  CommandResult _buildIndustry(GameState state, BuildIndustryCommand command) {
    final city = state.board.cityById(command.cityId);
    final slot = city.slots.firstWhere((slot) => slot.id == command.slotId);

    if (!slot.isEmpty) {
      return _reject(state, 'Slot ${command.slotId} is already occupied.');
    }

    if (!slot.allowedIndustries.contains(command.industryType)) {
      return _reject(
        state,
        'Slot ${command.slotId} does not allow ${command.industryType.name}.',
      );
    }

    final updatedSlot = slot.copyWith(
      occupyingPlayerId: command.playerId,
      industryType: command.industryType,
    );
    final updatedCity = city.copyWith(
      slots: [
        for (final candidate in city.slots)
          if (candidate.id == updatedSlot.id) updatedSlot else candidate,
      ],
    );
    final updatedBoard = state.board.replaceCity(updatedCity);
    final event = IndustryBuiltEvent(
      sequence: state.nextEventSequence,
      playerId: command.playerId,
      cityId: command.cityId,
      slotId: command.slotId,
      industryType: command.industryType,
    );
    final updatedState = state.copyWith(
      board: updatedBoard,
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );

    return CommandResult(
      status: CommandResultStatus.applied,
      state: updatedState,
      events: [event],
    );
  }

  CommandResult _reject(GameState state, String reason) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: reason,
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: state.copyWith(
        events: [...state.events, event],
        nextEventSequence: state.nextEventSequence + 1,
      ),
      events: [event],
      rejectionReason: reason,
    );
  }
}
```

- [ ] **Step 4: Remove unused import if analyzer reports it**

If `dart analyze` reports that `../domain/map.dart` is unused, remove this line from `game_engine.dart`:

```dart
import '../domain/map.dart';
```

- [ ] **Step 5: Run game_core tests**

Run:

```bash
cd /Users/mengxiangfu/Tableforge/packages/game_core
dart test
```

Expected: PASS for `new_game_test.dart` and `build_industry_test.dart`.

- [ ] **Step 6: Commit build command foundation**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git add packages/game_core
git commit -m "feat: support basic industry build command"
```

Expected: commit succeeds.

## Task 5: Add Minimal Map-First Flutter UI

**Files:**
- Create: `lib/features/game/game_screen.dart`
- Create: `lib/features/game/widgets/map_board.dart`
- Modify: `test/widget_test.dart`

- [ ] **Step 1: Write a widget test for the map-first shell**

Replace `test/widget_test.dart` with:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tableforge/app/tableforge_app.dart';

void main() {
  testWidgets('renders the map-first game shell', (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    expect(find.text('Tableforge'), findsOneWidget);
    expect(find.text('Canal Era'), findsOneWidget);
    expect(find.text('Human Player'), findsOneWidget);
    expect(find.text('Birmingham'), findsOneWidget);
    expect(find.text('Wolverhampton'), findsOneWidget);
    expect(find.text('Coventry'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run widget test to verify it fails**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
flutter test test/widget_test.dart
```

Expected: FAIL because `GameScreen` and map widgets are not implemented yet.

- [ ] **Step 3: Add game screen**

Write `lib/features/game/game_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'widgets/map_board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameState _state;

  @override
  void initState() {
    super.initState();
    _state = NewGame.create(seed: 42);
  }

  @override
  Widget build(BuildContext context) {
    final currentPlayer = _state.playerById(_state.currentPlayerId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableforge'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                _state.era == Era.canal ? 'Canal Era' : 'Rail Era',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    currentPlayer.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text('Money: ${currentPlayer.money}'),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MapBoard(board: _state.board),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actions',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      FilledButton(onPressed: null, child: Text('Build')),
                      OutlinedButton(onPressed: null, child: Text('Sell')),
                      OutlinedButton(onPressed: null, child: Text('Loan')),
                      OutlinedButton(onPressed: null, child: Text('Scout')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Add simple map board widget**

Write `lib/features/game/widgets/map_board.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

class MapBoard extends StatelessWidget {
  const MapBoard({required this.board, super.key});

  final BoardState board;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      minScale: 0.8,
      maxScale: 2.5,
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF4EFE2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  for (final link in board.links)
                    _MapLink(
                      from: board.cityById(link.fromCityId),
                      to: board.cityById(link.toCityId),
                      size: constraints.biggest,
                    ),
                  for (final city in board.cities)
                    _CityMarker(city: city, size: constraints.biggest),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CityMarker extends StatelessWidget {
  const _CityMarker({required this.city, required this.size});

  final City city;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: city.position.x * size.width - 48,
      top: city.position.y * size.height - 20,
      width: 96,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            city.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _MapLink extends StatelessWidget {
  const _MapLink({required this.from, required this.to, required this.size});

  final City from;
  final City to;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _MapLinkPainter(
        from: Offset(from.position.x * size.width, from.position.y * size.height),
        to: Offset(to.position.x * size.width, to.position.y * size.height),
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}

class _MapLinkPainter extends CustomPainter {
  const _MapLinkPainter({required this.from, required this.to, required this.color});

  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.7)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(from, to, paint);
  }

  @override
  bool shouldRepaint(covariant _MapLinkPainter oldDelegate) {
    return oldDelegate.from != from || oldDelegate.to != to || oldDelegate.color != color;
  }
}
```

- [ ] **Step 5: Run Flutter tests**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
flutter pub get
flutter test
```

Expected: PASS for widget test and package resolution.

- [ ] **Step 6: Commit minimal UI shell**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git add lib test pubspec.yaml pubspec.lock packages/game_core/pubspec.lock
git commit -m "feat: add minimal map-first Flutter shell"
```

Expected: commit succeeds. If `packages/game_core/pubspec.lock` does not exist, omit it from `git add`.

## Task 6: Analyze, Format, and Document Phase 1 Status

**Files:**
- Create: `README.md`
- Modify: any Dart files changed by `dart format`

- [ ] **Step 1: Run Dart format**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
dart format lib test packages/game_core/lib packages/game_core/test
```

Expected: files are formatted. If no files change, command still exits successfully.

- [ ] **Step 2: Run analyzer for app and core**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
flutter analyze
cd packages/game_core
dart analyze
```

Expected: both commands report no issues.

- [ ] **Step 3: Run all tests**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
flutter test
cd packages/game_core
dart test
```

Expected: all tests pass.

- [ ] **Step 4: Add README with current project status**

Write `README.md`:

```markdown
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
```

- [ ] **Step 5: Commit Phase 1 docs and formatting**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git add README.md docs/superpowers/plans/2026-07-09-tableforge-phase-1-foundation.md lib test packages/game_core
git commit -m "docs: add phase 1 implementation plan"
```

Expected: commit succeeds if there are staged changes. If only the plan was already committed in a previous step, skip duplicate commit.

## Task 7: Push Phase 1 Plan and Foundation Commits

**Files:**
- No file edits.

- [ ] **Step 1: Inspect local branch status**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git status --short --branch
git log --oneline --max-count=5
```

Expected: branch is `main`, ahead of `origin/main` by the new commits.

- [ ] **Step 2: Push to GitHub**

Run:

```bash
cd /Users/mengxiangfu/Tableforge
git push origin main
```

Expected: push succeeds.

## Self-Review

Spec coverage for Phase 1:

- Project skeleton: covered by Task 1.
- Pure Dart rules package: covered by Task 2 and Task 3.
- Foundational domain model: covered by Task 3.
- Deterministic setup: covered by Task 3 and `new_game_test.dart`.
- Command/event architecture: covered by Task 4.
- Minimal map-first UI shell: covered by Task 5.
- Testing, analyzer, formatting, docs: covered by Task 6.
- Push to repository: covered by Task 7.

Known intentional gaps from the full spec:

- Full rules, Mautoma, persistence, scoring, resource markets, cards, and LAN networking are not part of Phase 1. Each will need its own implementation plan.

Placeholder scan:

- No TBD/TODO/fill-in placeholders remain.
- All code steps include concrete file contents or commands.
- All commands include expected outcomes.

Type consistency:

- `Era`, `PlayerKind`, `IndustryType`, `GameState`, `BoardState`, `BuildIndustryCommand`, `CommandResult`, `GameEngine`, and `NewGame` are defined before use.
- Later UI code imports `game_core.dart`, which exports all referenced types.
- Test expectations match the initial seed map and new-game factory.
