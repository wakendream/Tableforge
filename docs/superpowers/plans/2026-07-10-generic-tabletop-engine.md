# Generic Tabletop Engine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild `packages/game_core` as a generic turn-based tabletop engine (state/command/event/rule/reducer/turn/replay), then migrate all Brass: Birmingham–specific concepts into a new `packages/brass_birmingham` package that consumes the engine, keeping the Flutter shell working throughout.

**Architecture:** `game_core` exposes only generic types: `GameState` (players + `Zone` map + free-form `attributes`), `GameCommand`/`GameEvent` (typed envelopes keyed by string `type`), a `Rule<C>` interface (validate + resolve) registered by type into `GameEngine`, an `EventReducer` interface that applies events to state, a `TurnStructure`/`EndCondition` pair for turn progression, and a `Replayer` that rebuilds state from an initial state + event list. `game_core`'s own tests prove genericity using a minimal fake "counting game" — no Birmingham concepts allowed in `game_core` tests. `brass_birmingham` is a new pure-Dart package that depends on `game_core` and implements every current Birmingham concept (cities, industry slots, links, the build-industry rule) as a `Rule`/`EventReducer`/`Zone` configuration, exposing a single `BirminghamGame.newGame(seed)` entry point. The Flutter app is rewired to depend on `brass_birmingham` instead of touching `game_core` Birmingham types directly.

**Tech Stack:** Dart 3 (sealed classes, pattern matching), `package:test` for `game_core`/`brass_birmingham`, Flutter widget tests for the app shell.

---

## File Structure

**`packages/game_core/` (rewritten — generic framework only):**

- `lib/game_core.dart` — barrel export (rewritten)
- `lib/src/state/zone.dart` — `Zone`, `ZoneEntity` (new)
- `lib/src/state/player_state.dart` — generic `PlayerState` (rewritten)
- `lib/src/state/game_state.dart` — generic `GameState` (rewritten)
- `lib/src/command/game_command.dart` — `GameCommand` abstract envelope (new)
- `lib/src/command/command_result.dart` — `CommandResult`, `CommandResultStatus` (moved/rewritten)
- `lib/src/event/game_event.dart` — `GameEvent` abstract envelope, `CommandRejectedEvent` (rewritten)
- `lib/src/rule/rule.dart` — `Rule<C extends GameCommand>`, `RuleResult` (new)
- `lib/src/rule/event_reducer.dart` — `EventReducer` (new)
- `lib/src/turn/turn_structure.dart` — `TurnStructure` (new)
- `lib/src/turn/end_condition.dart` — `EndCondition` (new)
- `lib/src/engine/game_engine.dart` — generic `GameEngine.apply` (rewritten)
- `lib/src/engine/replayer.dart` — `Replayer` (new)
- Delete: `lib/src/domain/map.dart`, `lib/src/domain/enums.dart`, `lib/src/domain/commands.dart` (old), `lib/src/domain/events.dart` (old), `lib/src/domain/player.dart` (old), `lib/src/domain/game_state.dart` (old), `lib/src/engine/new_game.dart`, `lib/src/data/seed_map.dart`
- `test/fakes/counting_game.dart` — minimal fake game used only by framework tests (new)
- `test/game_engine_test.dart` — engine apply/validate/resolve/reject behavior (rewritten, uses fake game)
- `test/replayer_test.dart` — replay rebuilds identical state from events (new)
- `test/turn_structure_test.dart` — turn advancement and end conditions (new)
- Delete: `test/build_industry_test.dart`, `test/new_game_test.dart` (Birmingham-specific, moving to new package)

**`packages/brass_birmingham/` (new package):**

- `pubspec.yaml` — new pure-Dart package, depends on `game_core` via path
- `lib/brass_birmingham.dart` — barrel export
- `lib/src/board_data.dart` — city/link static data as `Zone`/`ZoneEntity` attributes
- `lib/src/industry_type.dart` — `IndustryType` enum (moved from game_core)
- `lib/src/commands/build_industry_command.dart` — typed `BuildIndustryCommand`
- `lib/src/events/industry_built_event.dart` — typed `IndustryBuiltEvent`
- `lib/src/rules/build_industry_rule.dart` — `BuildIndustryRule implements Rule<BuildIndustryCommand>`
- `lib/src/reducers/industry_built_reducer.dart` — `IndustryBuiltReducer implements EventReducer`
- `lib/src/turn/birmingham_turn_structure.dart` — `BirminghamTurnStructure implements TurnStructure`
- `lib/src/queries/board_queries.dart` — typed read helpers (`cityAttributes`, `citySlots`, `slotById`, etc.) over `Zone`/`ZoneEntity`
- `lib/src/setup/birmingham_game.dart` — `BirminghamGame` with `newGame(seed)` returning `(GameEngine, GameState)`
- `test/build_industry_test.dart` — ported from game_core, using `BirminghamGame.newGame`
- `test/new_game_test.dart` — ported from game_core, using `BirminghamGame.newGame`

**Flutter app (`lib/`, root `pubspec.yaml`):**

- `pubspec.yaml` — add `brass_birmingham` path dependency
- `lib/features/game/game_screen.dart` — use `BirminghamGame.newGame`, read state via `brass_birmingham` query helpers
- `lib/features/game/widgets/map_board.dart` — read cities/links via `brass_birmingham` query helpers instead of `BoardState`/`City`
- `test/widget_test.dart` — no code changes expected; must keep passing with the same rendered text

---

## Task 1: Generic `Zone` / `ZoneEntity` state primitives

**Files:**
- Create: `packages/game_core/lib/src/state/zone.dart`
- Test: `packages/game_core/test/zone_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/game_core/test/zone_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  group('ZoneEntity', () {
    test('stores id and attributes', () {
      const entity = ZoneEntity(
        id: 'entity-1',
        attributes: {'label': 'Birmingham'},
      );

      expect(entity.id, 'entity-1');
      expect(entity.attributes['label'], 'Birmingham');
    });

    test('copyWith replaces attributes', () {
      const entity = ZoneEntity(id: 'entity-1', attributes: {'count': 1});
      final updated = entity.copyWith(attributes: {'count': 2});

      expect(updated.id, 'entity-1');
      expect(updated.attributes['count'], 2);
    });
  });

  group('Zone', () {
    test('stores id, entities, and attributes', () {
      const zone = Zone(
        id: 'map',
        entities: [ZoneEntity(id: 'city-1', attributes: {})],
        attributes: {'kind': 'board'},
      );

      expect(zone.id, 'map');
      expect(zone.entities, hasLength(1));
      expect(zone.attributes['kind'], 'board');
    });

    test('entityById finds a matching entity', () {
      const zone = Zone(
        id: 'map',
        entities: [
          ZoneEntity(id: 'city-1', attributes: {}),
          ZoneEntity(id: 'city-2', attributes: {}),
        ],
        attributes: {},
      );

      expect(zone.entityById('city-2')?.id, 'city-2');
    });

    test('entityById returns null when missing', () {
      const zone = Zone(id: 'map', entities: [], attributes: {});

      expect(zone.entityById('missing'), isNull);
    });

    test('replaceEntity swaps a matching entity by id', () {
      const zone = Zone(
        id: 'map',
        entities: [ZoneEntity(id: 'city-1', attributes: {'money': 1})],
        attributes: {},
      );

      final updated =
          zone.replaceEntity(const ZoneEntity(id: 'city-1', attributes: {'money': 2}));

      expect(updated.entityById('city-1')?.attributes['money'], 2);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/game_core && dart test test/zone_test.dart`
Expected: FAIL — `Zone`/`ZoneEntity` are not defined (compile error).

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/state/zone.dart

/// A single addressable item inside a [Zone]. Framework-agnostic: all
/// game-specific fields live in [attributes].
class ZoneEntity {
  const ZoneEntity({
    required this.id,
    required this.attributes,
  });

  final String id;
  final Map<String, Object?> attributes;

  ZoneEntity copyWith({Map<String, Object?>? attributes}) {
    return ZoneEntity(
      id: id,
      attributes: attributes ?? this.attributes,
    );
  }
}

/// A generic named region of game state (a map, a deck, a market, a
/// player's hand). The engine never inspects the contents of a zone; only
/// specific games interpret [entities] and [attributes].
class Zone {
  const Zone({
    required this.id,
    required this.entities,
    required this.attributes,
  });

  final String id;
  final List<ZoneEntity> entities;
  final Map<String, Object?> attributes;

  ZoneEntity? entityById(String entityId) {
    for (final entity in entities) {
      if (entity.id == entityId) {
        return entity;
      }
    }
    return null;
  }

  Zone replaceEntity(ZoneEntity updatedEntity) {
    return Zone(
      id: id,
      entities: [
        for (final entity in entities)
          if (entity.id == updatedEntity.id) updatedEntity else entity,
      ],
      attributes: attributes,
    );
  }

  Zone copyWith({
    List<ZoneEntity>? entities,
    Map<String, Object?>? attributes,
  }) {
    return Zone(
      id: id,
      entities: entities ?? this.entities,
      attributes: attributes ?? this.attributes,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/game_core && dart test test/zone_test.dart`
Expected: `entityById`/`replaceEntity` tests still fail because `zone.dart` is not exported yet — that's fine, the barrel export happens in Task 8. For now, add a temporary export so this task's test can pass in isolation:

Create `packages/game_core/lib/game_core.dart` with just:

```dart
export 'src/state/zone.dart';
```

Run again: `cd packages/game_core && dart test test/zone_test.dart`
Expected: PASS — 5/5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/state/zone.dart packages/game_core/lib/game_core.dart packages/game_core/test/zone_test.dart
git commit -m "feat(game_core): add generic Zone/ZoneEntity state primitives"
```

---

## Task 2: Generic `PlayerState` and `GameState`

**Files:**
- Create: `packages/game_core/lib/src/state/player_state.dart`
- Create: `packages/game_core/lib/src/state/game_state.dart`
- Modify: `packages/game_core/lib/game_core.dart`
- Delete: `packages/game_core/lib/src/domain/player.dart`
- Delete: `packages/game_core/lib/src/domain/game_state.dart`
- Delete: `packages/game_core/lib/src/domain/enums.dart`
- Delete: `packages/game_core/lib/src/domain/map.dart`
- Test: `packages/game_core/test/player_state_test.dart`
- Test: `packages/game_core/test/game_state_test.dart`

- [ ] **Step 1: Write the failing tests**

```dart
// packages/game_core/test/player_state_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('stores id, name, kind, and attributes', () {
    const player = PlayerState(
      id: 'human',
      name: 'Human Player',
      kind: 'human',
      attributes: {'money': 17},
    );

    expect(player.id, 'human');
    expect(player.name, 'Human Player');
    expect(player.kind, 'human');
    expect(player.attributes['money'], 17);
  });

  test('copyWith replaces attributes without touching id/name/kind', () {
    const player = PlayerState(
      id: 'human',
      name: 'Human Player',
      kind: 'human',
      attributes: {'money': 17},
    );

    final updated = player.copyWith(attributes: {'money': 20});

    expect(updated.id, 'human');
    expect(updated.name, 'Human Player');
    expect(updated.kind, 'human');
    expect(updated.attributes['money'], 20);
  });
}
```

```dart
// packages/game_core/test/game_state_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  GameState buildState() {
    return const GameState(
      seed: 42,
      turnNumber: 1,
      currentPlayerId: 'human',
      players: [
        PlayerState(id: 'human', name: 'Human', kind: 'human', attributes: {}),
        PlayerState(id: 'automa', name: 'Automa', kind: 'automa', attributes: {}),
      ],
      zones: {},
      attributes: {},
      events: [],
      nextEventSequence: 1,
      isEnded: false,
    );
  }

  test('playerById finds a matching player', () {
    final state = buildState();

    expect(state.playerById('automa')?.name, 'Automa');
  });

  test('playerById returns null when missing', () {
    final state = buildState();

    expect(state.playerById('missing'), isNull);
  });

  test('zoneById finds a matching zone', () {
    final state = buildState().copyWith(
      zones: {
        'map': const Zone(id: 'map', entities: [], attributes: {}),
      },
    );

    expect(state.zoneById('map')?.id, 'map');
  });

  test('zoneById returns null when missing', () {
    final state = buildState();

    expect(state.zoneById('missing'), isNull);
  });

  test('copyWith replaces only provided fields', () {
    final state = buildState();
    final updated = state.copyWith(turnNumber: 2, isEnded: true);

    expect(updated.turnNumber, 2);
    expect(updated.isEnded, isTrue);
    expect(updated.currentPlayerId, 'human');
    expect(updated.seed, 42);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd packages/game_core && dart test test/player_state_test.dart test/game_state_test.dart`
Expected: FAIL — `PlayerState`, `GameState`, `Zone` (already added in Task 1) types mismatch / not defined with these constructors.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/state/player_state.dart

/// A generic player. `kind` is an opaque string (e.g. `'human'`,
/// `'automa'`, `'remote'`) — the engine never branches on its value.
/// All game-specific fields (money, hand, score, ...) live in [attributes].
class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.kind,
    required this.attributes,
  });

  final String id;
  final String name;
  final String kind;
  final Map<String, Object?> attributes;

  PlayerState copyWith({
    String? name,
    String? kind,
    Map<String, Object?>? attributes,
  }) {
    return PlayerState(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      attributes: attributes ?? this.attributes,
    );
  }
}
```

```dart
// packages/game_core/lib/src/state/game_state.dart
import 'player_state.dart';
import 'zone.dart';
import '../event/game_event.dart';

/// The full state of a game in progress. Contains only generic
/// bookkeeping (players, zones, turn/event counters) plus a free-form
/// [attributes] bag for anything a specific game needs globally (era,
/// deck state, action counters, ...). The engine never interprets
/// [attributes] or the contents of [zones].
class GameState {
  const GameState({
    required this.seed,
    required this.turnNumber,
    required this.currentPlayerId,
    required this.players,
    required this.zones,
    required this.attributes,
    required this.events,
    required this.nextEventSequence,
    required this.isEnded,
  });

  final int seed;
  final int turnNumber;
  final String currentPlayerId;
  final List<PlayerState> players;
  final Map<String, Zone> zones;
  final Map<String, Object?> attributes;
  final List<GameEvent> events;
  final int nextEventSequence;
  final bool isEnded;

  PlayerState? playerById(String playerId) {
    for (final player in players) {
      if (player.id == playerId) {
        return player;
      }
    }
    return null;
  }

  Zone? zoneById(String zoneId) => zones[zoneId];

  GameState copyWith({
    int? turnNumber,
    String? currentPlayerId,
    List<PlayerState>? players,
    Map<String, Zone>? zones,
    Map<String, Object?>? attributes,
    List<GameEvent>? events,
    int? nextEventSequence,
    bool? isEnded,
  }) {
    return GameState(
      seed: seed,
      turnNumber: turnNumber ?? this.turnNumber,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      players: players ?? this.players,
      zones: zones ?? this.zones,
      attributes: attributes ?? this.attributes,
      events: events ?? this.events,
      nextEventSequence: nextEventSequence ?? this.nextEventSequence,
      isEnded: isEnded ?? this.isEnded,
    );
  }
}
```

`GameState` references `GameEvent`, which does not exist yet — create a placeholder now so this task compiles; Task 4 will replace it with the real implementation.

```dart
// packages/game_core/lib/src/event/game_event.dart

/// A fact that actually happened as a result of a legal command. Events
/// are the only way [GameState] changes. `type` and `payload` carry all
/// game-specific meaning; the engine only routes and sequences events.
abstract class GameEvent {
  const GameEvent();

  int get sequence;
  String get type;
  Map<String, Object?> get payload;
}
```

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
```

Delete the old Birmingham-specific domain files now that nothing references them:

```bash
rm packages/game_core/lib/src/domain/player.dart
rm packages/game_core/lib/src/domain/game_state.dart
rm packages/game_core/lib/src/domain/enums.dart
rm packages/game_core/lib/src/domain/map.dart
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd packages/game_core && dart test test/player_state_test.dart test/game_state_test.dart test/zone_test.dart`
Expected: PASS — 11/11 tests pass. Note this will break `packages/game_core/test/new_game_test.dart` and `test/build_industry_test.dart`, and the whole Flutter app — that's expected and handled in later tasks. For this task, run only the three test files listed above.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/state/player_state.dart packages/game_core/lib/src/state/game_state.dart packages/game_core/lib/src/event/game_event.dart packages/game_core/lib/game_core.dart packages/game_core/test/player_state_test.dart packages/game_core/test/game_state_test.dart
git rm packages/game_core/lib/src/domain/player.dart packages/game_core/lib/src/domain/game_state.dart packages/game_core/lib/src/domain/enums.dart packages/game_core/lib/src/domain/map.dart
git commit -m "feat(game_core): replace Birmingham-specific state with generic PlayerState/GameState/Zone"
```

---

## Task 3: Generic `GameCommand` and `CommandResult`

**Files:**
- Create: `packages/game_core/lib/src/command/game_command.dart`
- Create: `packages/game_core/lib/src/command/command_result.dart`
- Modify: `packages/game_core/lib/game_core.dart`
- Delete: `packages/game_core/lib/src/domain/commands.dart`
- Test: `packages/game_core/test/command_result_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/game_core/test/command_result_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

class _TestCommand extends GameCommand {
  const _TestCommand({required super.playerId});

  @override
  String get type => 'test.command';

  @override
  Map<String, Object?> get payload => const {};
}

void main() {
  test('GameCommand exposes playerId, type, and payload', () {
    const command = _TestCommand(playerId: 'human');

    expect(command.playerId, 'human');
    expect(command.type, 'test.command');
    expect(command.payload, isEmpty);
  });

  test('CommandResult.isApplied is true only when status is applied', () {
    const applied = CommandResult(
      status: CommandResultStatus.applied,
      state: null,
      events: [],
    );
    const rejected = CommandResult(
      status: CommandResultStatus.rejected,
      state: null,
      events: [],
      rejectionReason: 'nope',
    );

    expect(applied.isApplied, isTrue);
    expect(rejected.isApplied, isFalse);
    expect(rejected.rejectionReason, 'nope');
  });
}
```

Note: `CommandResult.state` is typed `GameState?` for this test's convenience — but production code always supplies a non-null `GameState`. Use `state: null` only works if the field is nullable; instead, use a real `GameState` fixture to avoid weakening the type. Replace the test's `state: null` with a real minimal `GameState`:

```dart
// packages/game_core/test/command_result_test.dart (corrected)
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

class _TestCommand extends GameCommand {
  const _TestCommand({required super.playerId});

  @override
  String get type => 'test.command';

  @override
  Map<String, Object?> get payload => const {};
}

GameState _fixtureState() {
  return const GameState(
    seed: 1,
    turnNumber: 1,
    currentPlayerId: 'human',
    players: [],
    zones: {},
    attributes: {},
    events: [],
    nextEventSequence: 1,
    isEnded: false,
  );
}

void main() {
  test('GameCommand exposes playerId, type, and payload', () {
    const command = _TestCommand(playerId: 'human');

    expect(command.playerId, 'human');
    expect(command.type, 'test.command');
    expect(command.payload, isEmpty);
  });

  test('CommandResult.isApplied is true only when status is applied', () {
    final state = _fixtureState();
    final applied = CommandResult(
      status: CommandResultStatus.applied,
      state: state,
      events: const [],
    );
    final rejected = CommandResult(
      status: CommandResultStatus.rejected,
      state: state,
      events: const [],
      rejectionReason: 'nope',
    );

    expect(applied.isApplied, isTrue);
    expect(rejected.isApplied, isFalse);
    expect(rejected.rejectionReason, 'nope');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/game_core && dart test test/command_result_test.dart`
Expected: FAIL — `GameCommand`, `CommandResult`, `CommandResultStatus` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/command/game_command.dart

/// Something a player (or the system) is attempting to do. A command may
/// be illegal — [Rule.validate] decides that. `type` selects which [Rule]
/// handles it; `payload` carries all game-specific parameters.
abstract class GameCommand {
  const GameCommand({required this.playerId});

  final String playerId;

  String get type;
  Map<String, Object?> get payload;
}
```

```dart
// packages/game_core/lib/src/command/command_result.dart
import '../event/game_event.dart';
import '../state/game_state.dart';

enum CommandResultStatus {
  applied,
  rejected,
}

/// The outcome of [GameEngine.apply]: either the command was applied
/// (state advanced, events produced) or rejected (state may still have
/// advanced only to record a [CommandRejectedEvent], events explains why).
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

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
export 'src/command/game_command.dart';
export 'src/command/command_result.dart';
```

Delete the old commands file:

```bash
rm packages/game_core/lib/src/domain/commands.dart
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/game_core && dart test test/command_result_test.dart`
Expected: PASS — 2/2 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/command/game_command.dart packages/game_core/lib/src/command/command_result.dart packages/game_core/lib/game_core.dart packages/game_core/test/command_result_test.dart
git rm packages/game_core/lib/src/domain/commands.dart
git commit -m "feat(game_core): add generic GameCommand/CommandResult envelopes"
```

---

## Task 4: `CommandRejectedEvent` and `RuleResult`

**Files:**
- Modify: `packages/game_core/lib/src/event/game_event.dart`
- Create: `packages/game_core/lib/src/rule/rule.dart`
- Modify: `packages/game_core/lib/game_core.dart`
- Delete: `packages/game_core/lib/src/domain/events.dart`
- Test: `packages/game_core/test/game_event_test.dart`
- Test: `packages/game_core/test/rule_test.dart`

- [ ] **Step 1: Write the failing tests**

```dart
// packages/game_core/test/game_event_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('CommandRejectedEvent carries sequence, type, and reason payload', () {
    const event = CommandRejectedEvent(sequence: 3, reason: 'Unknown command type: foo');

    expect(event.sequence, 3);
    expect(event.type, 'command.rejected');
    expect(event.payload['reason'], 'Unknown command type: foo');
    expect(event.reason, 'Unknown command type: foo');
  });
}
```

```dart
// packages/game_core/test/rule_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('RuleResult.legal() is legal with no reason', () {
    final result = RuleResult.legal();

    expect(result.isLegal, isTrue);
    expect(result.reason, isNull);
  });

  test('RuleResult.illegal(reason) is not legal and carries the reason', () {
    final result = RuleResult.illegal('slot occupied');

    expect(result.isLegal, isFalse);
    expect(result.reason, 'slot occupied');
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd packages/game_core && dart test test/game_event_test.dart test/rule_test.dart`
Expected: FAIL — `CommandRejectedEvent`, `RuleResult` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/event/game_event.dart

/// A fact that actually happened as a result of a legal command. Events
/// are the only way [GameState] changes. `type` and `payload` carry all
/// game-specific meaning; the engine only routes and sequences events.
abstract class GameEvent {
  const GameEvent();

  int get sequence;
  String get type;
  Map<String, Object?> get payload;
}

/// Produced by [GameEngine.apply] whenever a command is illegal or
/// unroutable. Always present in `game_core` regardless of which specific
/// game is running, so every game gets a consistent rejection event.
class CommandRejectedEvent extends GameEvent {
  const CommandRejectedEvent({
    required this.sequence,
    required this.reason,
  });

  @override
  final int sequence;

  final String reason;

  @override
  String get type => 'command.rejected';

  @override
  Map<String, Object?> get payload => {'reason': reason};
}
```

```dart
// packages/game_core/lib/src/rule/rule.dart
import '../command/game_command.dart';
import '../event/game_event.dart';
import '../state/game_state.dart';

/// The outcome of [Rule.validate]: either the command is legal, or it is
/// not and [reason] explains why (used to build [CommandRejectedEvent]).
class RuleResult {
  const RuleResult._(this.isLegal, this.reason);

  factory RuleResult.legal() => const RuleResult._(true, null);
  factory RuleResult.illegal(String reason) => RuleResult._(false, reason);

  final bool isLegal;
  final String? reason;
}

/// A single game rule: it knows how to validate one command type and,
/// once validated, resolve it into the events that should happen. Rules
/// never mutate [GameState] directly — only [EventReducer]s do that.
abstract class Rule<C extends GameCommand> {
  String get commandType;

  RuleResult validate(GameState state, C command);
  List<GameEvent> resolve(GameState state, C command);
}
```

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
export 'src/command/game_command.dart';
export 'src/command/command_result.dart';
export 'src/rule/rule.dart';
```

Delete the old events file:

```bash
rm packages/game_core/lib/src/domain/events.dart
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd packages/game_core && dart test test/game_event_test.dart test/rule_test.dart`
Expected: PASS — 3/3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/event/game_event.dart packages/game_core/lib/src/rule/rule.dart packages/game_core/lib/game_core.dart packages/game_core/test/game_event_test.dart packages/game_core/test/rule_test.dart
git rm packages/game_core/lib/src/domain/events.dart
git commit -m "feat(game_core): add CommandRejectedEvent and Rule/RuleResult"
```

---

## Task 5: `EventReducer`, `TurnStructure`, `EndCondition`

**Files:**
- Create: `packages/game_core/lib/src/rule/event_reducer.dart`
- Create: `packages/game_core/lib/src/turn/turn_structure.dart`
- Create: `packages/game_core/lib/src/turn/end_condition.dart`
- Modify: `packages/game_core/lib/game_core.dart`
- Test: `packages/game_core/test/fakes/counting_game.dart`
- Test: `packages/game_core/test/turn_structure_test.dart`

This task introduces the fake "counting game" used by every subsequent framework test — it is intentionally trivial and contains no Birmingham concepts.

- [ ] **Step 1: Write the failing test**

```dart
// packages/game_core/test/fakes/counting_game.dart
//
// A minimal fake game used only to test game_core's genericity. The game
// has one player, one zone ("counter") holding a single entity ("value")
// whose `count` attribute starts at 0. The only command increments it.
// The game ends when count reaches 3.
import 'package:game_core/game_core.dart';

class IncrementCommand extends GameCommand {
  const IncrementCommand({required super.playerId});

  @override
  String get type => 'counting.increment';

  @override
  Map<String, Object?> get payload => const {};
}

class IncrementedEvent extends GameEvent {
  const IncrementedEvent({required this.sequence, required this.newCount});

  @override
  final int sequence;

  final int newCount;

  @override
  String get type => 'counting.incremented';

  @override
  Map<String, Object?> get payload => {'newCount': newCount};
}

class IncrementRule implements Rule<IncrementCommand> {
  @override
  String get commandType => 'counting.increment';

  @override
  RuleResult validate(GameState state, IncrementCommand command) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    final count = counter.attributes['count']! as int;
    if (count >= 3) {
      return RuleResult.illegal('Counter already reached the limit.');
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, IncrementCommand command) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    final count = counter.attributes['count']! as int;
    return [
      IncrementedEvent(sequence: state.nextEventSequence, newCount: count + 1),
    ];
  }
}

class IncrementReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is IncrementedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final incremented = event as IncrementedEvent;
    final counterZone = state.zoneById('counter')!;
    final updatedZone = counterZone.replaceEntity(
      ZoneEntity(id: 'value', attributes: {'count': incremented.newCount}),
    );
    return state.copyWith(
      zones: {...state.zones, 'counter': updatedZone},
    );
  }
}

class SinglePlayerTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;
}

class CounterReachedLimitCondition implements EndCondition {
  @override
  bool isGameEnded(GameState state) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    return (counter.attributes['count']! as int) >= 3;
  }
}

GameState createCountingGameState() {
  return const GameState(
    seed: 1,
    turnNumber: 1,
    currentPlayerId: 'player-1',
    players: [
      PlayerState(id: 'player-1', name: 'Player One', kind: 'human', attributes: {}),
    ],
    zones: {
      'counter': Zone(
        id: 'counter',
        entities: [ZoneEntity(id: 'value', attributes: {'count': 0})],
        attributes: {},
      ),
    },
    attributes: {},
    events: [],
    nextEventSequence: 1,
    isEnded: false,
  );
}
```

```dart
// packages/game_core/test/turn_structure_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

import 'fakes/counting_game.dart';

void main() {
  test('SinglePlayerTurnStructure always keeps the same current player', () {
    final state = createCountingGameState();
    final turnStructure = SinglePlayerTurnStructure();

    expect(turnStructure.nextPlayerId(state), 'player-1');
    expect(turnStructure.isTurnComplete(state), isTrue);
  });

  test('CounterReachedLimitCondition is false below the limit', () {
    final state = createCountingGameState();
    final condition = CounterReachedLimitCondition();

    expect(condition.isGameEnded(state), isFalse);
  });

  test('CounterReachedLimitCondition is true at the limit', () {
    final state = createCountingGameState();
    final zone = state.zoneById('counter')!;
    final updatedState = state.copyWith(
      zones: {
        ...state.zones,
        'counter': zone.replaceEntity(
          const ZoneEntity(id: 'value', attributes: {'count': 3}),
        ),
      },
    );
    final condition = CounterReachedLimitCondition();

    expect(condition.isGameEnded(updatedState), isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/game_core && dart test test/turn_structure_test.dart`
Expected: FAIL — `EventReducer`, `TurnStructure`, `EndCondition` not defined (compile error in `counting_game.dart`).

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/rule/event_reducer.dart
import '../event/game_event.dart';
import '../state/game_state.dart';

/// Applies one kind of event to [GameState]. Every event type produced by
/// any [Rule] must have exactly one reducer registered for it — a missing
/// reducer is a game-package configuration bug, not a runtime rejection,
/// and should surface immediately during development/testing.
abstract class EventReducer {
  bool canApply(GameEvent event);
  GameState apply(GameState state, GameEvent event);
}
```

```dart
// packages/game_core/lib/src/turn/turn_structure.dart
import '../state/game_state.dart';

/// Decides whose turn is next and whether the current turn is finished.
/// The engine calls this after every applied command; specific games
/// implement whatever turn order and action-count rules they need.
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
}
```

```dart
// packages/game_core/lib/src/turn/end_condition.dart
import '../state/game_state.dart';

/// Checked by the engine after every applied command. If any registered
/// [EndCondition] returns true, the engine marks [GameState.isEnded].
abstract class EndCondition {
  bool isGameEnded(GameState state);
}
```

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
export 'src/command/game_command.dart';
export 'src/command/command_result.dart';
export 'src/rule/rule.dart';
export 'src/rule/event_reducer.dart';
export 'src/turn/turn_structure.dart';
export 'src/turn/end_condition.dart';
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/game_core && dart test test/turn_structure_test.dart`
Expected: PASS — 3/3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/rule/event_reducer.dart packages/game_core/lib/src/turn/turn_structure.dart packages/game_core/lib/src/turn/end_condition.dart packages/game_core/lib/game_core.dart packages/game_core/test/fakes/counting_game.dart packages/game_core/test/turn_structure_test.dart
git commit -m "feat(game_core): add EventReducer/TurnStructure/EndCondition and fake counting game"
```

---

## Task 6: Generic `GameEngine`

**Files:**
- Create: `packages/game_core/lib/src/engine/game_engine.dart` (new location)
- Modify: `packages/game_core/lib/game_core.dart`
- Delete: `packages/game_core/lib/src/engine/new_game.dart`
- Test: `packages/game_core/test/game_engine_test.dart`
- Delete: `packages/game_core/test/build_industry_test.dart`
- Delete: `packages/game_core/test/new_game_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/game_core/test/game_engine_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

import 'fakes/counting_game.dart';

void main() {
  GameEngine buildEngine() {
    return GameEngine(
      rules: [IncrementRule()],
      reducers: [IncrementReducer()],
      turnStructure: SinglePlayerTurnStructure(),
      endConditions: [CounterReachedLimitCondition()],
    );
  }

  test('applies a legal command, advances state, and returns its events', () {
    final engine = buildEngine();
    final state = createCountingGameState();

    final result = engine.apply(state, const IncrementCommand(playerId: 'player-1'));

    expect(result.isApplied, isTrue);
    expect(result.rejectionReason, isNull);
    expect(result.events, hasLength(1));
    expect(result.events.single, isA<IncrementedEvent>());
    final counter = result.state.zoneById('counter')!.entityById('value')!;
    expect(counter.attributes['count'], 1);
    expect(result.state.events, hasLength(1));
    expect(result.state.nextEventSequence, 2);
  });

  test('rejects an unknown command type', () {
    final engine = GameEngine(
      rules: const [],
      reducers: const [],
      turnStructure: SinglePlayerTurnStructure(),
      endConditions: const [],
    );
    final state = createCountingGameState();

    final result = engine.apply(state, const IncrementCommand(playerId: 'player-1'));

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Unknown command type: counting.increment');
    expect(result.events.single, isA<CommandRejectedEvent>());
  });

  test('rejects an illegal command via Rule.validate', () {
    final engine = buildEngine();
    var state = createCountingGameState();
    for (var i = 0; i < 3; i++) {
      state = engine.apply(state, const IncrementCommand(playerId: 'player-1')).state;
    }

    final result = engine.apply(state, const IncrementCommand(playerId: 'player-1'));

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Counter already reached the limit.');
  });

  test('marks isEnded true once an end condition is met', () {
    final engine = buildEngine();
    var state = createCountingGameState();
    for (var i = 0; i < 3; i++) {
      final result = engine.apply(state, const IncrementCommand(playerId: 'player-1'));
      state = result.state;
    }

    expect(state.isEnded, isTrue);
  });

  test('throws when an event has no registered reducer', () {
    final engine = GameEngine(
      rules: [IncrementRule()],
      reducers: const [],
      turnStructure: SinglePlayerTurnStructure(),
      endConditions: const [],
    );
    final state = createCountingGameState();

    expect(
      () => engine.apply(state, const IncrementCommand(playerId: 'player-1')),
      throwsStateError,
    );
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/game_core && dart test test/game_engine_test.dart`
Expected: FAIL — `GameEngine` constructor with named `rules`/`reducers`/`turnStructure`/`endConditions` does not exist yet.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/engine/game_engine.dart
import '../command/command_result.dart';
import '../command/game_command.dart';
import '../event/game_event.dart';
import '../rule/event_reducer.dart';
import '../rule/rule.dart';
import '../state/game_state.dart';
import '../turn/end_condition.dart';
import '../turn/turn_structure.dart';

/// The generic engine loop shared by every game built on `game_core`.
/// It knows nothing about any specific game's rules — it only routes
/// commands to the [Rule] registered for their `type`, applies the
/// resulting events through [EventReducer]s, and checks turn/end state.
class GameEngine {
  GameEngine({
    required List<Rule> rules,
    required List<EventReducer> reducers,
    required this.turnStructure,
    required List<EndCondition> endConditions,
  })  : _rulesByType = {for (final rule in rules) rule.commandType: rule},
        _reducers = reducers,
        _endConditions = endConditions;

  final Map<String, Rule> _rulesByType;
  final List<EventReducer> _reducers;
  final List<EndCondition> _endConditions;
  final TurnStructure turnStructure;

  CommandResult apply(GameState state, GameCommand command) {
    final rule = _rulesByType[command.type];
    if (rule == null) {
      return _reject(state, 'Unknown command type: ${command.type}');
    }

    final legality = rule.validate(state, command);
    if (!legality.isLegal) {
      return _reject(state, legality.reason!);
    }

    final events = rule.resolve(state, command);
    var nextState = state;
    for (final event in events) {
      nextState = _applyEvent(nextState, event);
    }

    nextState = _checkEndConditions(nextState);

    return CommandResult(
      status: CommandResultStatus.applied,
      state: nextState,
      events: events,
    );
  }

  GameState _applyEvent(GameState state, GameEvent event) {
    EventReducer? matchingReducer;
    for (final reducer in _reducers) {
      if (reducer.canApply(event)) {
        matchingReducer = reducer;
        break;
      }
    }
    if (matchingReducer == null) {
      throw StateError('No reducer registered for event type "${event.type}".');
    }

    final stateWithEvent = state.copyWith(
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );
    return matchingReducer.apply(stateWithEvent, event);
  }

  GameState _checkEndConditions(GameState state) {
    for (final condition in _endConditions) {
      if (condition.isGameEnded(state)) {
        return state.copyWith(isEnded: true);
      }
    }
    return state;
  }

  CommandResult _reject(GameState state, String reason) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: reason,
    );
    final nextState = state.copyWith(
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: nextState,
      events: [event],
      rejectionReason: reason,
    );
  }
}
```

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
export 'src/command/game_command.dart';
export 'src/command/command_result.dart';
export 'src/rule/rule.dart';
export 'src/rule/event_reducer.dart';
export 'src/turn/turn_structure.dart';
export 'src/turn/end_condition.dart';
export 'src/engine/game_engine.dart';
```

Delete files that are now superseded:

```bash
rm packages/game_core/lib/src/engine/new_game.dart
rm packages/game_core/test/build_industry_test.dart
rm packages/game_core/test/new_game_test.dart
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/game_core && dart test test/game_engine_test.dart`
Expected: PASS — 5/5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/game_core/lib/src/engine/game_engine.dart packages/game_core/lib/game_core.dart packages/game_core/test/game_engine_test.dart
git rm packages/game_core/lib/src/engine/new_game.dart packages/game_core/test/build_industry_test.dart packages/game_core/test/new_game_test.dart
git commit -m "feat(game_core): rewrite GameEngine as a generic rule/reducer/turn loop"
```

---

## Task 7: `Replayer`

**Files:**
- Create: `packages/game_core/lib/src/engine/replayer.dart`
- Modify: `packages/game_core/lib/game_core.dart`
- Test: `packages/game_core/test/replayer_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/game_core/test/replayer_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

import 'fakes/counting_game.dart';

void main() {
  test('replay rebuilds identical state from an initial state and events', () {
    final engine = GameEngine(
      rules: [IncrementRule()],
      reducers: [IncrementReducer()],
      turnStructure: SinglePlayerTurnStructure(),
      endConditions: [CounterReachedLimitCondition()],
    );
    final initialState = createCountingGameState();

    var liveState = initialState;
    for (var i = 0; i < 2; i++) {
      liveState =
          engine.apply(liveState, const IncrementCommand(playerId: 'player-1')).state;
    }

    final replayer = Replayer(reducers: [IncrementReducer()]);
    final replayedState = replayer.replay(initialState, liveState.events);

    final liveCounter = liveState.zoneById('counter')!.entityById('value')!;
    final replayedCounter = replayedState.zoneById('counter')!.entityById('value')!;
    expect(replayedCounter.attributes['count'], liveCounter.attributes['count']);
    expect(replayedState.events, hasLength(liveState.events.length));
    expect(replayedState.nextEventSequence, liveState.nextEventSequence);
  });

  test('replay throws when an event has no registered reducer', () {
    final initialState = createCountingGameState();
    final events = [const IncrementedEvent(sequence: 1, newCount: 1)];
    final replayer = Replayer(reducers: const []);

    expect(() => replayer.replay(initialState, events), throwsStateError);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/game_core && dart test test/replayer_test.dart`
Expected: FAIL — `Replayer` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/game_core/lib/src/engine/replayer.dart
import '../event/game_event.dart';
import '../rule/event_reducer.dart';
import '../state/game_state.dart';

/// Rebuilds a [GameState] by applying a recorded event list on top of an
/// initial state. This is what makes state fully derivable from
/// `initialState + events` — the basis for save/load, debugging, and
/// future network state sync.
class Replayer {
  Replayer({required List<EventReducer> reducers}) : _reducers = reducers;

  final List<EventReducer> _reducers;

  GameState replay(GameState initialState, List<GameEvent> events) {
    var state = initialState.copyWith(events: const [], nextEventSequence: 1);
    for (final event in events) {
      state = _applyEvent(state, event);
    }
    return state;
  }

  GameState _applyEvent(GameState state, GameEvent event) {
    EventReducer? matchingReducer;
    for (final reducer in _reducers) {
      if (reducer.canApply(event)) {
        matchingReducer = reducer;
        break;
      }
    }
    if (matchingReducer == null) {
      throw StateError('No reducer registered for event type "${event.type}".');
    }

    final stateWithEvent = state.copyWith(
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );
    return matchingReducer.apply(stateWithEvent, event);
  }
}
```

Update the barrel export:

```dart
// packages/game_core/lib/game_core.dart
export 'src/state/zone.dart';
export 'src/state/player_state.dart';
export 'src/state/game_state.dart';
export 'src/event/game_event.dart';
export 'src/command/game_command.dart';
export 'src/command/command_result.dart';
export 'src/rule/rule.dart';
export 'src/rule/event_reducer.dart';
export 'src/turn/turn_structure.dart';
export 'src/turn/end_condition.dart';
export 'src/engine/game_engine.dart';
export 'src/engine/replayer.dart';
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/game_core && dart test test/replayer_test.dart`
Expected: PASS — 2/2 tests pass.

- [ ] **Step 5: Run the full game_core suite and analyzer**

Run: `cd packages/game_core && dart test && dart analyze`
Expected: All tests pass (should be around 26 tests across all files created in Tasks 1-7); analyzer reports no issues. If analyzer flags anything (e.g. unused old `lib/src/domain/` directory), remove leftover empty directories:

```bash
rmdir packages/game_core/lib/src/domain 2>/dev/null || true
```

- [ ] **Step 6: Commit**

```bash
git add packages/game_core/lib/src/engine/replayer.dart packages/game_core/lib/game_core.dart packages/game_core/test/replayer_test.dart
git commit -m "feat(game_core): add Replayer for event-sourced state reconstruction"
```

---

## Task 8: Create `brass_birmingham` package skeleton

**Files:**
- Create: `packages/brass_birmingham/pubspec.yaml`
- Create: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Create: `packages/brass_birmingham/lib/src/industry_type.dart`

- [ ] **Step 1: Create the package manifest**

```yaml
# packages/brass_birmingham/pubspec.yaml
name: brass_birmingham
description: Brass Birmingham-style rules implemented on top of game_core.
version: 0.1.0
publish_to: "none"

environment:
  sdk: ">=3.4.0 <4.0.0"

dependencies:
  game_core:
    path: ../game_core

dev_dependencies:
  lints: ^4.0.0
  test: ^1.25.0
```

- [ ] **Step 2: Add the `IndustryType` enum (moved from game_core)**

```dart
// packages/brass_birmingham/lib/src/industry_type.dart
enum IndustryType {
  cottonMill,
  brewery,
  coalMine,
  ironWorks,
  manufacturer,
  pottery,
}
```

- [ ] **Step 3: Create the barrel export**

```dart
// packages/brass_birmingham/lib/brass_birmingham.dart
export 'src/industry_type.dart';
```

- [ ] **Step 4: Fetch dependencies and verify the package resolves**

Run: `cd packages/brass_birmingham && dart pub get`
Expected: `Got dependencies!` with `game_core` resolved from the local path.

- [ ] **Step 5: Commit**

```bash
git add packages/brass_birmingham/pubspec.yaml packages/brass_birmingham/lib/brass_birmingham.dart packages/brass_birmingham/lib/src/industry_type.dart packages/brass_birmingham/pubspec.lock
git commit -m "chore(brass_birmingham): create package skeleton depending on game_core"
```

---

## Task 9: Board data and query helpers as `Zone`/`ZoneEntity`

**Files:**
- Create: `packages/brass_birmingham/lib/src/board_data.dart`
- Create: `packages/brass_birmingham/lib/src/queries/board_queries.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Test: `packages/brass_birmingham/test/board_queries_test.dart`

City attribute schema (documented here since it's used across every remaining task):
- `ZoneEntity` for a city: `id` = city id (e.g. `'birmingham'`), `attributes`: `{'name': String, 'x': double, 'y': double, 'slots': List<Map<String, Object?>>}`.
- Each entry in `slots` is a `Map<String, Object?>` with keys: `'id'` (String), `'allowedIndustries'` (`List<IndustryType>`), `'occupyingPlayerId'` (`String?`), `'industryType'` (`IndustryType?`).
- Links live in the same `'map'` zone's `attributes['links']` as a `List<Map<String, Object?>>` with keys `'id'`, `'fromCityId'`, `'toCityId'`.

- [ ] **Step 1: Write the failing test**

```dart
// packages/brass_birmingham/test/board_queries_test.dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('seedMapZone contains three cities and two links', () {
    final zone = BoardData.seedMapZone();

    expect(zone.id, 'map');
    expect(zone.entities, hasLength(3));
    expect(BoardQueries.links(zone), hasLength(2));
  });

  test('cityName reads the city display name', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;

    expect(BoardQueries.cityName(birmingham), 'Birmingham');
  });

  test('cityPosition reads normalized x/y', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;

    expect(BoardQueries.cityPosition(birmingham), (x: 0.50, y: 0.52));
  });

  test('citySlots reads typed slot data', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;
    final slots = BoardQueries.citySlots(birmingham);

    expect(slots, hasLength(2));
    expect(slots.first.id, 'birmingham-slot-1');
    expect(
      slots.first.allowedIndustries,
      containsAll([IndustryType.manufacturer, IndustryType.ironWorks]),
    );
    expect(slots.first.occupyingPlayerId, isNull);
    expect(slots.first.industryType, isNull);
  });

  test('SlotData.isEmpty is true when unoccupied', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(birmingham).first;

    expect(slot.isEmpty, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/brass_birmingham && dart test test/board_queries_test.dart`
Expected: FAIL — `BoardData`, `BoardQueries` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/brass_birmingham/lib/src/board_data.dart
import 'package:game_core/game_core.dart';

import 'industry_type.dart';

/// Static seed data for the initial three-city map, expressed as a
/// generic [Zone] so `game_core` never needs to know what a "city" is.
class BoardData {
  const BoardData._();

  static Zone seedMapZone() {
    return Zone(
      id: 'map',
      attributes: {
        'links': [
          {
            'id': 'birmingham-wolverhampton',
            'fromCityId': 'birmingham',
            'toCityId': 'wolverhampton',
          },
          {
            'id': 'birmingham-coventry',
            'fromCityId': 'birmingham',
            'toCityId': 'coventry',
          },
        ],
      },
      entities: [
        ZoneEntity(
          id: 'birmingham',
          attributes: {
            'name': 'Birmingham',
            'x': 0.50,
            'y': 0.52,
            'slots': [
              {
                'id': 'birmingham-slot-1',
                'allowedIndustries': [
                  IndustryType.manufacturer,
                  IndustryType.ironWorks,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
              },
              {
                'id': 'birmingham-slot-2',
                'allowedIndustries': [
                  IndustryType.brewery,
                  IndustryType.cottonMill,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
              },
            ],
          },
        ),
        ZoneEntity(
          id: 'wolverhampton',
          attributes: {
            'name': 'Wolverhampton',
            'x': 0.30,
            'y': 0.34,
            'slots': [
              {
                'id': 'wolverhampton-slot-1',
                'allowedIndustries': [
                  IndustryType.coalMine,
                  IndustryType.ironWorks,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
              },
            ],
          },
        ),
        ZoneEntity(
          id: 'coventry',
          attributes: {
            'name': 'Coventry',
            'x': 0.70,
            'y': 0.70,
            'slots': [
              {
                'id': 'coventry-slot-1',
                'allowedIndustries': [
                  IndustryType.manufacturer,
                  IndustryType.pottery,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
              },
            ],
          },
        ),
      ],
    );
  }
}
```

```dart
// packages/brass_birmingham/lib/src/queries/board_queries.dart
import 'package:game_core/game_core.dart';

import '../industry_type.dart';

/// Typed view over one city's industry slot data. Backed by a plain
/// `Map<String, Object?>` inside a [ZoneEntity]'s `attributes['slots']`.
class SlotData {
  const SlotData({
    required this.id,
    required this.allowedIndustries,
    required this.occupyingPlayerId,
    required this.industryType,
  });

  final String id;
  final List<IndustryType> allowedIndustries;
  final String? occupyingPlayerId;
  final IndustryType? industryType;

  bool get isEmpty => occupyingPlayerId == null;

  static SlotData fromAttributes(Map<String, Object?> attributes) {
    return SlotData(
      id: attributes['id']! as String,
      allowedIndustries: (attributes['allowedIndustries']! as List)
          .cast<IndustryType>(),
      occupyingPlayerId: attributes['occupyingPlayerId'] as String?,
      industryType: attributes['industryType'] as IndustryType?,
    );
  }

  Map<String, Object?> toAttributes() {
    return {
      'id': id,
      'allowedIndustries': allowedIndustries,
      'occupyingPlayerId': occupyingPlayerId,
      'industryType': industryType,
    };
  }

  SlotData copyWith({
    String? occupyingPlayerId,
    IndustryType? industryType,
  }) {
    return SlotData(
      id: id,
      allowedIndustries: allowedIndustries,
      occupyingPlayerId: occupyingPlayerId ?? this.occupyingPlayerId,
      industryType: industryType ?? this.industryType,
    );
  }
}

class LinkData {
  const LinkData({
    required this.id,
    required this.fromCityId,
    required this.toCityId,
  });

  final String id;
  final String fromCityId;
  final String toCityId;

  static LinkData fromAttributes(Map<String, Object?> attributes) {
    return LinkData(
      id: attributes['id']! as String,
      fromCityId: attributes['fromCityId']! as String,
      toCityId: attributes['toCityId']! as String,
    );
  }
}

/// Typed read/write helpers over the `'map'` [Zone] and its city
/// [ZoneEntity]s. This is the only place in `brass_birmingham` that knows
/// the raw attribute-map shape defined in [BoardData].
class BoardQueries {
  const BoardQueries._();

  static String cityName(ZoneEntity city) => city.attributes['name']! as String;

  static ({double x, double y}) cityPosition(ZoneEntity city) {
    return (
      x: city.attributes['x']! as double,
      y: city.attributes['y']! as double,
    );
  }

  static List<SlotData> citySlots(ZoneEntity city) {
    final rawSlots = (city.attributes['slots']! as List)
        .cast<Map<String, Object?>>();
    return rawSlots.map(SlotData.fromAttributes).toList();
  }

  static ZoneEntity withSlots(ZoneEntity city, List<SlotData> slots) {
    return city.copyWith(
      attributes: {
        ...city.attributes,
        'slots': slots.map((slot) => slot.toAttributes()).toList(),
      },
    );
  }

  static List<LinkData> links(Zone mapZone) {
    final rawLinks =
        (mapZone.attributes['links']! as List).cast<Map<String, Object?>>();
    return rawLinks.map(LinkData.fromAttributes).toList();
  }
}
```

Update the barrel export:

```dart
// packages/brass_birmingham/lib/brass_birmingham.dart
export 'src/industry_type.dart';
export 'src/board_data.dart';
export 'src/queries/board_queries.dart';
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/brass_birmingham && dart test test/board_queries_test.dart`
Expected: PASS — 5/5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/brass_birmingham/lib/src/board_data.dart packages/brass_birmingham/lib/src/queries/board_queries.dart packages/brass_birmingham/lib/brass_birmingham.dart packages/brass_birmingham/test/board_queries_test.dart
git commit -m "feat(brass_birmingham): add seed map data and typed board query helpers"
```

---

## Task 10: `BuildIndustryCommand`, `IndustryBuiltEvent`, `BuildIndustryRule`, `IndustryBuiltReducer`

**Files:**
- Create: `packages/brass_birmingham/lib/src/commands/build_industry_command.dart`
- Create: `packages/brass_birmingham/lib/src/events/industry_built_event.dart`
- Create: `packages/brass_birmingham/lib/src/rules/build_industry_rule.dart`
- Create: `packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Test: `packages/brass_birmingham/test/build_industry_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/brass_birmingham/test/build_industry_test.dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  GameState buildInitialState() {
    return GameState(
      seed: 42,
      turnNumber: 1,
      currentPlayerId: 'human',
      players: const [
        PlayerState(id: 'human', name: 'Human Player', kind: 'human', attributes: {}),
        PlayerState(id: 'automa', name: 'Mautoma', kind: 'automa', attributes: {}),
      ],
      zones: {'map': BoardData.seedMapZone()},
      attributes: const {},
      events: const [],
      nextEventSequence: 1,
      isEnded: false,
    );
  }

  GameEngine buildEngine() {
    return GameEngine(
      rules: [BuildIndustryRule()],
      reducers: [IndustryBuiltReducer()],
      turnStructure: _NoopTurnStructure(),
      endConditions: const [],
    );
  }

  test('builds an allowed industry into an empty city slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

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

    final city = result.state.zoneById('map')!.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(city)
        .firstWhere((slot) => slot.id == 'birmingham-slot-1');
    expect(slot.occupyingPlayerId, 'human');
    expect(slot.industryType, IndustryType.manufacturer);

    expect(result.events, hasLength(1));
    expect(result.events.single, isA<IndustryBuiltEvent>());
  });

  test('rejects building an industry that the slot does not allow', () {
    final engine = buildEngine();
    final initial = buildInitialState();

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
    expect(
      result.rejectionReason,
      'Slot birmingham-slot-1 does not allow brewery.',
    );
  });

  test('rejects building into an occupied slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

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
        playerId: 'automa',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.ironWorks,
      ),
    );

    expect(second.isApplied, isFalse);
    expect(second.rejectionReason, 'Slot birmingham-slot-1 is already occupied.');
  });

  test('rejects building into an unknown city', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'nowhere',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'City nowhere does not exist.');
  });

  test('rejects building into an unknown slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'no-such-slot',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Slot no-such-slot does not exist in city birmingham.');
  });
}

class _NoopTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/brass_birmingham && dart test test/build_industry_test.dart`
Expected: FAIL — `BuildIndustryCommand`, `IndustryBuiltEvent`, `BuildIndustryRule`, `IndustryBuiltReducer` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/brass_birmingham/lib/src/commands/build_industry_command.dart
import 'package:game_core/game_core.dart';

import '../industry_type.dart';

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

  @override
  String get type => 'birmingham.buildIndustry';

  @override
  Map<String, Object?> get payload => {
        'cityId': cityId,
        'slotId': slotId,
        'industryType': industryType,
      };
}
```

```dart
// packages/brass_birmingham/lib/src/events/industry_built_event.dart
import 'package:game_core/game_core.dart';

import '../industry_type.dart';

class IndustryBuiltEvent extends GameEvent {
  const IndustryBuiltEvent({
    required this.sequence,
    required this.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  @override
  final int sequence;

  final String playerId;
  final String cityId;
  final String slotId;
  final IndustryType industryType;

  @override
  String get type => 'birmingham.industryBuilt';

  @override
  Map<String, Object?> get payload => {
        'playerId': playerId,
        'cityId': cityId,
        'slotId': slotId,
        'industryType': industryType,
      };
}
```

```dart
// packages/brass_birmingham/lib/src/rules/build_industry_rule.dart
import 'package:game_core/game_core.dart';

import '../commands/build_industry_command.dart';
import '../events/industry_built_event.dart';
import '../queries/board_queries.dart';

class BuildIndustryRule implements Rule<BuildIndustryCommand> {
  @override
  String get commandType => 'birmingham.buildIndustry';

  @override
  RuleResult validate(GameState state, BuildIndustryCommand command) {
    final city = state.zoneById('map')!.entityById(command.cityId);
    if (city == null) {
      return RuleResult.illegal('City ${command.cityId} does not exist.');
    }

    final slot = BoardQueries.citySlots(city)
        .where((slot) => slot.id == command.slotId)
        .firstOrNull;
    if (slot == null) {
      return RuleResult.illegal(
        'Slot ${command.slotId} does not exist in city ${command.cityId}.',
      );
    }

    if (!slot.isEmpty) {
      return RuleResult.illegal('Slot ${command.slotId} is already occupied.');
    }

    if (!slot.allowedIndustries.contains(command.industryType)) {
      return RuleResult.illegal(
        'Slot ${command.slotId} does not allow ${command.industryType.name}.',
      );
    }

    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, BuildIndustryCommand command) {
    return [
      IndustryBuiltEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cityId: command.cityId,
        slotId: command.slotId,
        industryType: command.industryType,
      ),
    ];
  }
}
```

`firstOrNull` requires `package:collection` — add it as a dependency instead of hand-rolling a null-safe search:

```yaml
# packages/brass_birmingham/pubspec.yaml (add under dependencies:)
  collection: ^1.18.0
```

Add the import to `build_industry_rule.dart`:

```dart
import 'package:collection/collection.dart';
```

(full corrected top-of-file imports for `build_industry_rule.dart`):

```dart
// packages/brass_birmingham/lib/src/rules/build_industry_rule.dart
import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/build_industry_command.dart';
import '../events/industry_built_event.dart';
import '../queries/board_queries.dart';

// ... rest unchanged from above
```

```dart
// packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart
import 'package:game_core/game_core.dart';

import '../events/industry_built_event.dart';
import '../queries/board_queries.dart';

class IndustryBuiltReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is IndustryBuiltEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final built = event as IndustryBuiltEvent;
    final mapZone = state.zoneById('map')!;
    final city = mapZone.entityById(built.cityId)!;

    final updatedSlots = BoardQueries.citySlots(city).map((slot) {
      if (slot.id != built.slotId) {
        return slot;
      }
      return slot.copyWith(
        occupyingPlayerId: built.playerId,
        industryType: built.industryType,
      );
    }).toList();

    final updatedCity = BoardQueries.withSlots(city, updatedSlots);
    final updatedZone = mapZone.replaceEntity(updatedCity);

    return state.copyWith(zones: {...state.zones, 'map': updatedZone});
  }
}
```

Update the barrel export:

```dart
// packages/brass_birmingham/lib/brass_birmingham.dart
export 'src/industry_type.dart';
export 'src/board_data.dart';
export 'src/queries/board_queries.dart';
export 'src/commands/build_industry_command.dart';
export 'src/events/industry_built_event.dart';
export 'src/rules/build_industry_rule.dart';
export 'src/reducers/industry_built_reducer.dart';
```

Fetch the new dependency:

Run: `cd packages/brass_birmingham && dart pub get`
Expected: `Got dependencies!`

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/brass_birmingham && dart test test/build_industry_test.dart`
Expected: PASS — 5/5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add packages/brass_birmingham/lib/src/commands/build_industry_command.dart packages/brass_birmingham/lib/src/events/industry_built_event.dart packages/brass_birmingham/lib/src/rules/build_industry_rule.dart packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart packages/brass_birmingham/lib/brass_birmingham.dart packages/brass_birmingham/pubspec.yaml packages/brass_birmingham/pubspec.lock packages/brass_birmingham/test/build_industry_test.dart
git commit -m "feat(brass_birmingham): port BuildIndustryCommand/Rule/Reducer onto game_core"
```

---

## Task 11: `BirminghamTurnStructure` and `BirminghamGame.newGame`

**Files:**
- Create: `packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart`
- Create: `packages/brass_birmingham/lib/src/setup/birmingham_game.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Test: `packages/brass_birmingham/test/new_game_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// packages/brass_birmingham/test/new_game_test.dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('creates a deterministic two-player canal era game', () {
    final game = BirminghamGame.newGame(seed: 42);

    expect(game.state.attributes['era'], 'canal');
    expect(game.state.players, hasLength(2));
    expect(game.state.currentPlayerId, 'human');
    expect(game.state.zones['map']!.entities, hasLength(3));
    expect(game.state.events, isEmpty);
  });

  test('newGame players start with expected money and income', () {
    final game = BirminghamGame.newGame(seed: 42);

    final human = game.state.playerById('human')!;
    expect(human.attributes['money'], 17);
    expect(human.attributes['income'], 10);
    expect(human.attributes['score'], 0);

    final automa = game.state.playerById('automa')!;
    expect(automa.attributes['money'], 0);
    expect(automa.attributes['income'], 0);
  });

  test('engine can apply a BuildIndustryCommand on the assembled game', () {
    final game = BirminghamGame.newGame(seed: 42);

    final result = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd packages/brass_birmingham && dart test test/new_game_test.dart`
Expected: FAIL — `BirminghamGame` not defined.

- [ ] **Step 3: Write minimal implementation**

```dart
// packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart
import 'package:game_core/game_core.dart';

/// Alternates between the two seeded players ('human' and 'automa')
/// after every applied command. Birmingham's real two-action-per-turn
/// structure will refine this later; for the v1 skeleton one command
/// completes the turn.
class BirminghamTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) {
    return state.currentPlayerId == 'human' ? 'automa' : 'human';
  }

  @override
  bool isTurnComplete(GameState state) => true;
}
```

```dart
// packages/brass_birmingham/lib/src/setup/birmingham_game.dart
import 'package:game_core/game_core.dart';

import '../board_data.dart';
import '../reducers/industry_built_reducer.dart';
import '../rules/build_industry_rule.dart';
import '../turn/birmingham_turn_structure.dart';

/// A configured Birmingham game: a [GameEngine] wired with every
/// Birmingham rule/reducer, and the initial [GameState] to run it on.
/// This is the only entry point other packages (Flutter app, CLI, tests)
/// should use to start a Birmingham game.
class BirminghamGame {
  const BirminghamGame({required this.engine, required this.state});

  final GameEngine engine;
  final GameState state;

  static BirminghamGame newGame({required int seed}) {
    final engine = GameEngine(
      rules: [BuildIndustryRule()],
      reducers: [IndustryBuiltReducer()],
      turnStructure: BirminghamTurnStructure(),
      endConditions: const [],
    );

    final state = GameState(
      seed: seed,
      turnNumber: 1,
      currentPlayerId: 'human',
      players: const [
        PlayerState(
          id: 'human',
          name: 'Human Player',
          kind: 'human',
          attributes: {'money': 17, 'income': 10, 'score': 0},
        ),
        PlayerState(
          id: 'automa',
          name: 'Mautoma',
          kind: 'automa',
          attributes: {'money': 0, 'income': 0, 'score': 0},
        ),
      ],
      zones: {'map': BoardData.seedMapZone()},
      attributes: const {'era': 'canal'},
      events: const [],
      nextEventSequence: 1,
      isEnded: false,
    );

    return BirminghamGame(engine: engine, state: state);
  }
}
```

Update the barrel export:

```dart
// packages/brass_birmingham/lib/brass_birmingham.dart
export 'src/industry_type.dart';
export 'src/board_data.dart';
export 'src/queries/board_queries.dart';
export 'src/commands/build_industry_command.dart';
export 'src/events/industry_built_event.dart';
export 'src/rules/build_industry_rule.dart';
export 'src/reducers/industry_built_reducer.dart';
export 'src/turn/birmingham_turn_structure.dart';
export 'src/setup/birmingham_game.dart';
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd packages/brass_birmingham && dart test test/new_game_test.dart`
Expected: PASS — 3/3 tests pass.

- [ ] **Step 5: Run the full brass_birmingham suite and analyzer**

Run: `cd packages/brass_birmingham && dart test && dart analyze`
Expected: All tests pass (13 tests total across Tasks 9-11); analyzer reports no issues.

- [ ] **Step 6: Commit**

```bash
git add packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart packages/brass_birmingham/lib/src/setup/birmingham_game.dart packages/brass_birmingham/lib/brass_birmingham.dart packages/brass_birmingham/test/new_game_test.dart
git commit -m "feat(brass_birmingham): add BirminghamTurnStructure and BirminghamGame.newGame entry point"
```

---

## Task 12: Rewire the Flutter app onto `brass_birmingham`

**Files:**
- Modify: `pubspec.yaml`
- Modify: `lib/features/game/game_screen.dart`
- Modify: `lib/features/game/widgets/map_board.dart`
- Test: `test/widget_test.dart` (no content changes expected, just must keep passing)

- [ ] **Step 1: Add the `brass_birmingham` dependency**

```yaml
# pubspec.yaml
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
  brass_birmingham:
    path: packages/brass_birmingham

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
```

Run: `flutter pub get`
Expected: `Got dependencies!`

- [ ] **Step 2: Confirm the widget test still describes the same shell (no change needed)**

Read `test/widget_test.dart` — it asserts on rendered text only ('Tableforge', 'Canal Era', 'Human Player', 'Birmingham', 'Wolverhampton', 'Coventry', 'Actions'), so no edits are needed here. It will fail to compile transitively until Steps 3-4 update the screen and map widgets — that's expected mid-task.

- [ ] **Step 3: Rewrite `MapBoard` to read from `brass_birmingham` query helpers**

```dart
// lib/features/game/widgets/map_board.dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

class MapBoard extends StatelessWidget {
  const MapBoard({required this.mapZone, super.key});

  final Zone mapZone;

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
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  for (final link in BoardQueries.links(mapZone))
                    _MapLink(
                      from: mapZone.entityById(link.fromCityId)!,
                      to: mapZone.entityById(link.toCityId)!,
                      size: constraints.biggest,
                    ),
                  for (final city in mapZone.entities)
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

  final ZoneEntity city;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final position = BoardQueries.cityPosition(city);
    return Positioned(
      left: position.x * size.width - 48,
      top: position.y * size.height - 20,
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
            BoardQueries.cityName(city),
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

  final ZoneEntity from;
  final ZoneEntity to;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final fromPosition = BoardQueries.cityPosition(from);
    final toPosition = BoardQueries.cityPosition(to);
    return CustomPaint(
      size: size,
      painter: _MapLinkPainter(
        from: Offset(fromPosition.x * size.width, fromPosition.y * size.height),
        to: Offset(toPosition.x * size.width, toPosition.y * size.height),
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}

class _MapLinkPainter extends CustomPainter {
  const _MapLinkPainter(
      {required this.from, required this.to, required this.color});

  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(from, to, paint);
  }

  @override
  bool shouldRepaint(covariant _MapLinkPainter oldDelegate) {
    return oldDelegate.from != from ||
        oldDelegate.to != to ||
        oldDelegate.color != color;
  }
}
```

- [ ] **Step 4: Rewrite `GameScreen` to use `BirminghamGame.newGame`**

```dart
// lib/features/game/game_screen.dart
import 'package:brass_birmingham/brass_birmingham.dart';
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
    _state = BirminghamGame.newGame(seed: 42).state;
  }

  @override
  Widget build(BuildContext context) {
    final currentPlayer = _state.playerById(_state.currentPlayerId)!;
    final era = _state.attributes['era'] == 'canal' ? 'Canal Era' : 'Rail Era';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableforge'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                era,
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
                Text('Money: ${currentPlayer.attributes['money']}'),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MapBoard(mapZone: _state.zoneById('map')!),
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
                  top: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant),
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
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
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

- [ ] **Step 5: Run the widget test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS — 1/1 test passes, same assertions as before ('Tableforge', 'Canal Era', 'Human Player', 'Birmingham', 'Wolverhampton', 'Coventry', 'Actions').

- [ ] **Step 6: Run the full Flutter analyzer**

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/game/game_screen.dart lib/features/game/widgets/map_board.dart
git commit -m "feat(app): rewire GameScreen and MapBoard onto brass_birmingham/game_core"
```

---

## Task 13: Update README and full workspace verification

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Update the README's status and structure sections**

```markdown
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
```

- [ ] **Step 2: Run the entire workspace verification in order**

```bash
cd packages/game_core && dart test && dart analyze && cd -
cd packages/brass_birmingham && dart test && dart analyze && cd -
flutter test && flutter analyze
```

Expected: every command reports all tests passing and no analyzer issues.

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "docs: describe the generic engine + brass_birmingham package split"
```
