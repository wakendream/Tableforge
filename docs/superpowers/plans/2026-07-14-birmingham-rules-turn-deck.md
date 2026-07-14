# Birmingham Rules, Turns, Decks, and Mautoma Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add API-callable Birmingham rule actions, automatic two-action turn advancement, deck mechanics, and a minimal Mautoma policy on top of the existing generic tabletop engine.

**Architecture:** `game_core` remains generic and only gains the ability to ask a configured `TurnStructure` to advance state after a successful command. `brass_birmingham` owns all action-count fields, deck zones, command/event/rule/reducer implementations, and Mautoma decision policy. All behavior is verified through API-level tests that call `GameEngine.apply` directly.

**Tech Stack:** Dart packages, `package:test`, `game_core`, `brass_birmingham`, immutable value updates via `copyWith`, and seeded `dart:math Random` for deterministic deck order.

---

## File Structure

**Modify `packages/game_core`:**
- `lib/src/turn/turn_structure.dart` — add `GameState advanceTurn(GameState state)`.
- `lib/src/engine/game_engine.dart` — after applying command events, call `turnStructure.isTurnComplete` and `turnStructure.advanceTurn`.
- `test/fakes/counting_game.dart` — update fake turn structure to implement `advanceTurn`.
- `test/game_engine_test.dart` — add a regression test proving a successful command can auto-advance turns and a rejected command does not.
- `test/turn_structure_test.dart` — update interface expectations.

**Modify `packages/brass_birmingham`:**
- `lib/src/turn/birmingham_turn_structure.dart` — implement two-action turn completion and `advanceTurn`.
- `lib/src/setup/birmingham_game.dart` — register all new rules/reducers and seed draw/discard zones, player hands, and `actionsTakenThisTurn`.
- `lib/src/board_data.dart` — add seeded deck data and `builtByPlayerId`/`sold` fields to map data.
- `lib/src/queries/board_queries.dart` — expose link ownership and slot sold state through typed helpers.
- `lib/src/reducers/industry_built_reducer.dart` — increment action count and reset `sold` on build.
- `lib/brass_birmingham.dart` — export new API types.

**Create `packages/brass_birmingham`:**
- `lib/src/commands/take_loan_command.dart`
- `lib/src/commands/build_link_command.dart`
- `lib/src/commands/develop_command.dart`
- `lib/src/commands/sell_goods_command.dart`
- `lib/src/commands/draw_cards_command.dart`
- `lib/src/commands/discard_cards_command.dart`
- `lib/src/commands/scout_command.dart`
- `lib/src/events/loan_taken_event.dart`
- `lib/src/events/link_built_event.dart`
- `lib/src/events/slot_developed_event.dart`
- `lib/src/events/goods_sold_event.dart`
- `lib/src/events/cards_drawn_event.dart`
- `lib/src/events/cards_discarded_event.dart`
- `lib/src/events/scouted_event.dart`
- `lib/src/rules/take_loan_rule.dart`
- `lib/src/rules/build_link_rule.dart`
- `lib/src/rules/develop_rule.dart`
- `lib/src/rules/sell_goods_rule.dart`
- `lib/src/rules/draw_cards_rule.dart`
- `lib/src/rules/discard_cards_rule.dart`
- `lib/src/rules/scout_rule.dart`
- `lib/src/reducers/loan_taken_reducer.dart`
- `lib/src/reducers/link_built_reducer.dart`
- `lib/src/reducers/slot_developed_reducer.dart`
- `lib/src/reducers/goods_sold_reducer.dart`
- `lib/src/reducers/cards_drawn_reducer.dart`
- `lib/src/reducers/cards_discarded_reducer.dart`
- `lib/src/reducers/scouted_reducer.dart`
- `lib/src/mautoma/mautoma_policy.dart`
- `lib/src/mautoma/first_legal_mautoma_policy.dart`
- `lib/src/utils/action_counter.dart` — shared helper for incrementing `actionsTakenThisTurn`.

**Tests:**
- `packages/brass_birmingham/test/birmingham_turn_test.dart`
- `packages/brass_birmingham/test/deck_test.dart`
- `packages/brass_birmingham/test/take_loan_test.dart`
- `packages/brass_birmingham/test/build_link_test.dart`
- `packages/brass_birmingham/test/develop_test.dart`
- `packages/brass_birmingham/test/sell_goods_test.dart`
- `packages/brass_birmingham/test/scout_test.dart`
- `packages/brass_birmingham/test/mautoma_policy_test.dart`
- Update existing `build_industry_test.dart`, `board_queries_test.dart`, and `new_game_test.dart`.

---

### Task 1: Add Generic Automatic Turn Advancement

**Files:**
- Modify: `packages/game_core/lib/src/turn/turn_structure.dart`
- Modify: `packages/game_core/lib/src/engine/game_engine.dart`
- Modify: `packages/game_core/test/fakes/counting_game.dart`
- Modify: `packages/game_core/test/game_engine_test.dart`
- Modify: `packages/game_core/test/turn_structure_test.dart`

- [ ] **Step 1: Write failing game_core tests**

Add these tests to `packages/game_core/test/game_engine_test.dart`:

```dart
test('advances turn after a successful command when turn is complete', () {
  final engine = buildEngine();
  final state = createCountingGameState();

  final result = engine.apply(
    state,
    const IncrementCommand(playerId: 'player-1'),
  );

  expect(result.isApplied, isTrue);
  expect(result.state.turnNumber, state.turnNumber + 1);
  expect(result.state.currentPlayerId, 'player-1');
});

test('does not advance turn after a rejected command', () {
  final engine = buildEngine();
  final state = createCountingGameState();

  final result = engine.apply(
    state,
    const UnknownCountingCommand(playerId: 'player-1'),
  );

  expect(result.isRejected, isTrue);
  expect(result.state.turnNumber, state.turnNumber);
  expect(result.state.currentPlayerId, state.currentPlayerId);
});
```

Add this helper command to `packages/game_core/test/fakes/counting_game.dart`:

```dart
class UnknownCountingCommand extends GameCommand {
  const UnknownCountingCommand({required super.playerId});

  @override
  String get type => 'counting.unknown';

  @override
  Map<String, Object?> get payload => const {};
}
```

- [ ] **Step 2: Run failing tests**

Run:

```bash
cd packages/game_core
dart test test/game_engine_test.dart
```

Expected: compile failure because `TurnStructure.advanceTurn` does not exist yet, or test failure because `turnNumber` does not advance.

- [ ] **Step 3: Extend `TurnStructure`**

Change `packages/game_core/lib/src/turn/turn_structure.dart` to:

```dart
import '../state/game_state.dart';

/// Decides whose turn is next and whether the current turn is finished.
/// The engine calls this after every applied command; specific games
/// implement whatever turn order and action-count rules they need.
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
  GameState advanceTurn(GameState state);
}
```

- [ ] **Step 4: Update fake turn structure**

In `packages/game_core/test/fakes/counting_game.dart`, update `SinglePlayerTurnStructure`:

```dart
class SinglePlayerTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;

  @override
  GameState advanceTurn(GameState state) {
    return state.copyWith(turnNumber: state.turnNumber + 1);
  }
}
```

- [ ] **Step 5: Update `GameEngine.apply`**

In `packages/game_core/lib/src/engine/game_engine.dart`, replace:

```dart
nextState = _checkEndConditions(nextState);
```

with:

```dart
if (turnStructure.isTurnComplete(nextState)) {
  nextState = turnStructure.advanceTurn(nextState);
}

nextState = _checkEndConditions(nextState);
```

- [ ] **Step 6: Update turn structure test**

In `packages/game_core/test/turn_structure_test.dart`, extend the first test:

```dart
test('SinglePlayerTurnStructure always keeps the same current player', () {
  final state = createCountingGameState();
  final turnStructure = SinglePlayerTurnStructure();

  expect(turnStructure.nextPlayerId(state), 'player-1');
  expect(turnStructure.isTurnComplete(state), isTrue);

  final advanced = turnStructure.advanceTurn(state);
  expect(advanced.currentPlayerId, 'player-1');
  expect(advanced.turnNumber, state.turnNumber + 1);
});
```

- [ ] **Step 7: Verify and commit**

Run:

```bash
cd packages/game_core
dart format lib test
dart analyze
dart test
```

Expected: all tests pass and analyzer reports no issues.

Commit:

```bash
git add packages/game_core/lib/src/turn/turn_structure.dart \
  packages/game_core/lib/src/engine/game_engine.dart \
  packages/game_core/test/fakes/counting_game.dart \
  packages/game_core/test/game_engine_test.dart \
  packages/game_core/test/turn_structure_test.dart
git commit -m "feat(game_core): advance turns after applied commands"
```

---

### Task 2: Add Birmingham Turn Counter Helpers and Two-Action Turn Structure

**Files:**
- Create: `packages/brass_birmingham/lib/src/utils/action_counter.dart`
- Modify: `packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart`
- Modify: `packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart`
- Modify: `packages/brass_birmingham/lib/src/setup/birmingham_game.dart`
- Modify: `packages/brass_birmingham/test/build_industry_test.dart`
- Create: `packages/brass_birmingham/test/birmingham_turn_test.dart`

- [ ] **Step 1: Write failing Birmingham turn tests**

Create `packages/brass_birmingham/test/birmingham_turn_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('two applied actions advance from human to automa and reset action count', () {
    final game = BirminghamGame.newGame(seed: 42);

    final first = game.engine.apply(
      game.state,
      const TakeLoanCommand(playerId: 'human'),
    );
    expect(first.isApplied, isTrue);
    expect(first.state.currentPlayerId, 'human');
    expect(first.state.attributes['actionsTakenThisTurn'], 1);

    final second = game.engine.apply(
      first.state,
      const TakeLoanCommand(playerId: 'human'),
    );
    expect(second.isApplied, isTrue);
    expect(second.state.currentPlayerId, 'automa');
    expect(second.state.attributes['actionsTakenThisTurn'], 0);
    expect(second.state.turnNumber, 2);
  });

  test('rejected commands do not increment action count or advance turn', () {
    final game = BirminghamGame.newGame(seed: 42);

    final result = game.engine.apply(
      game.state,
      const BuildLinkCommand(playerId: 'human', linkId: 'missing'),
    );

    expect(result.isRejected, isTrue);
    expect(result.state.currentPlayerId, 'human');
    expect(result.state.turnNumber, 1);
    expect(result.state.attributes['actionsTakenThisTurn'], 0);
  });
}
```

This test references `TakeLoanCommand` and `BuildLinkCommand`, which are added in later tasks. If implementing strictly task-by-task, initially replace those commands with two legal `BuildIndustryCommand`s targeting different empty slots, then update the test after Task 4. The final version must use distinct action commands as shown.

- [ ] **Step 2: Add action counter helper**

Create `packages/brass_birmingham/lib/src/utils/action_counter.dart`:

```dart
import 'package:game_core/game_core.dart';

const actionsTakenThisTurnKey = 'actionsTakenThisTurn';

int actionsTakenThisTurn(GameState state) {
  return state.attributes[actionsTakenThisTurnKey] as int? ?? 0;
}

Map<String, Object?> incrementActionCount(GameState state) {
  return {
    ...state.attributes,
    actionsTakenThisTurnKey: actionsTakenThisTurn(state) + 1,
  };
}

Map<String, Object?> resetActionCount(GameState state) {
  return {
    ...state.attributes,
    actionsTakenThisTurnKey: 0,
  };
}
```

- [ ] **Step 3: Implement two-action turn structure**

Replace `packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart` with:

```dart
import 'package:game_core/game_core.dart';

import '../utils/action_counter.dart';

/// Birmingham uses two actions per player turn. Action reducers increment
/// `actionsTakenThisTurn`; the generic engine asks this structure whether the
/// turn is complete after every successfully applied command.
class BirminghamTurnStructure implements TurnStructure {
  static const actionsPerTurn = 2;

  @override
  String nextPlayerId(GameState state) {
    final currentIndex = state.players.indexWhere(
      (player) => player.id == state.currentPlayerId,
    );
    final nextIndex = (currentIndex + 1) % state.players.length;
    return state.players[nextIndex].id;
  }

  @override
  bool isTurnComplete(GameState state) {
    return actionsTakenThisTurn(state) >= actionsPerTurn;
  }

  @override
  GameState advanceTurn(GameState state) {
    return state.copyWith(
      turnNumber: state.turnNumber + 1,
      currentPlayerId: nextPlayerId(state),
      attributes: resetActionCount(state),
    );
  }
}
```

- [ ] **Step 4: Increment build action count**

In `packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart`, import the helper:

```dart
import '../utils/action_counter.dart';
```

Then include `attributes: incrementActionCount(state)` in the returned `GameState.copyWith`.

Also ensure built slots reset `sold` to false once Task 7 adds sold support.

- [ ] **Step 5: Initialize action count and hands**

In `BirminghamGame.newGame`, change global attributes to include:

```dart
attributes: const {'era': 'canal', 'actionsTakenThisTurn': 0},
```

Add empty hands to both seeded players:

```dart
attributes: {'money': 17, 'income': 10, 'score': 0, 'hand': []}
```

and:

```dart
attributes: {'money': 0, 'income': 0, 'score': 0, 'hand': []}
```

- [ ] **Step 6: Update existing build test initial states**

In `packages/brass_birmingham/test/build_industry_test.dart`, add `attributes: const {'actionsTakenThisTurn': 0}` to test states so build reducers can increment it. If the test uses `_NoopTurnStructure`, update it to implement:

```dart
@override
GameState advanceTurn(GameState state) => state;
```

- [ ] **Step 7: Verify and commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/build_industry_test.dart test/new_game_test.dart
```

Expected: tests pass after dependent command placeholders are handled.

Commit:

```bash
git add packages/brass_birmingham/lib/src/utils/action_counter.dart \
  packages/brass_birmingham/lib/src/turn/birmingham_turn_structure.dart \
  packages/brass_birmingham/lib/src/reducers/industry_built_reducer.dart \
  packages/brass_birmingham/lib/src/setup/birmingham_game.dart \
  packages/brass_birmingham/test/build_industry_test.dart \
  packages/brass_birmingham/test/birmingham_turn_test.dart
git commit -m "feat(brass_birmingham): add two-action turn advancement"
```

---

### Task 3: Add Deck Zones and Card Draw/Discard Actions

**Files:**
- Modify: `packages/brass_birmingham/lib/src/board_data.dart`
- Create: `packages/brass_birmingham/lib/src/commands/draw_cards_command.dart`
- Create: `packages/brass_birmingham/lib/src/commands/discard_cards_command.dart`
- Create: `packages/brass_birmingham/lib/src/events/cards_drawn_event.dart`
- Create: `packages/brass_birmingham/lib/src/events/cards_discarded_event.dart`
- Create: `packages/brass_birmingham/lib/src/rules/draw_cards_rule.dart`
- Create: `packages/brass_birmingham/lib/src/rules/discard_cards_rule.dart`
- Create: `packages/brass_birmingham/lib/src/reducers/cards_drawn_reducer.dart`
- Create: `packages/brass_birmingham/lib/src/reducers/cards_discarded_reducer.dart`
- Modify: `packages/brass_birmingham/lib/src/setup/birmingham_game.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Create: `packages/brass_birmingham/test/deck_test.dart`

- [ ] **Step 1: Write deck tests**

Create `packages/brass_birmingham/test/deck_test.dart` with tests for deterministic deck order, draw success, draw rejection, discard success, and discard rejection:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('same seed creates the same draw deck order', () {
    final first = BirminghamGame.newGame(seed: 42).state.zoneById('drawDeck')!;
    final second = BirminghamGame.newGame(seed: 42).state.zoneById('drawDeck')!;

    expect(first.entities.map((card) => card.id), second.entities.map((card) => card.id));
  });

  test('different seeds can create a different draw deck order', () {
    final first = BirminghamGame.newGame(seed: 1).state.zoneById('drawDeck')!;
    final second = BirminghamGame.newGame(seed: 2).state.zoneById('drawDeck')!;

    expect(first.entities.map((card) => card.id), isNot(second.entities.map((card) => card.id)));
  });

  test('draw cards moves cards from drawDeck to player hand', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 2),
    );

    final human = result.state.playerById('human')!;
    final hand = human.attributes['hand']! as List<Object?>;

    expect(result.isApplied, isTrue);
    expect(hand, hasLength(2));
    expect(result.state.zoneById('drawDeck')!.entities, hasLength(6));
    expect(result.state.attributes['actionsTakenThisTurn'], 0);
  });

  test('rejects drawing more cards than the deck contains', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 99),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Draw deck only has 8 cards, cannot draw 99.');
  });

  test('discard cards moves cards from hand to discardPile', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 2),
    );
    final hand = drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardIds = hand
        .cast<Map<String, Object?>>()
        .map((card) => card['id']! as String)
        .toList();

    final discarded = game.engine.apply(
      drawn.state,
      DiscardCardsCommand(playerId: 'human', cardIds: cardIds),
    );

    expect(discarded.isApplied, isTrue);
    expect(discarded.state.playerById('human')!.attributes['hand'], isEmpty);
    expect(discarded.state.zoneById('discardPile')!.entities, hasLength(2));
    expect(discarded.state.attributes['actionsTakenThisTurn'], 0);
  });

  test('rejects discarding a card that is not in hand', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DiscardCardsCommand(playerId: 'human', cardIds: ['missing-card']),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Card missing-card is not in hand.');
  });
}
```

- [ ] **Step 2: Add seeded deck data**

In `board_data.dart`, import `dart:math`:

```dart
import 'dart:math';
```

Add:

```dart
static Zone seedDrawDeckZone({required int seed}) {
  final cards = [
    const ZoneEntity(id: 'city-birmingham', attributes: {'kind': 'city', 'cityId': 'birmingham'}),
    const ZoneEntity(id: 'city-wolverhampton', attributes: {'kind': 'city', 'cityId': 'wolverhampton'}),
    const ZoneEntity(id: 'city-coventry', attributes: {'kind': 'city', 'cityId': 'coventry'}),
    const ZoneEntity(id: 'industry-cotton-mill', attributes: {'kind': 'industry', 'industryTypes': [IndustryType.cottonMill]}),
    const ZoneEntity(id: 'industry-brewery', attributes: {'kind': 'industry', 'industryTypes': [IndustryType.brewery]}),
    const ZoneEntity(id: 'industry-coal-mine', attributes: {'kind': 'industry', 'industryTypes': [IndustryType.coalMine]}),
    const ZoneEntity(id: 'industry-manufacturer-pottery', attributes: {'kind': 'industry', 'industryTypes': [IndustryType.manufacturer, IndustryType.pottery]}),
    const ZoneEntity(id: 'wild-card', attributes: {'kind': 'wild'}),
  ];

  final random = Random(seed);
  final shuffled = [...cards]..shuffle(random);

  return Zone(id: 'drawDeck', entities: shuffled, attributes: const {});
}
```

- [ ] **Step 3: Add command/event/rule/reducer files**

Use the existing `BuildIndustryCommand` and `IndustryBuiltEvent` pattern. Commands:

```dart
class DrawCardsCommand extends GameCommand {
  const DrawCardsCommand({required super.playerId, required this.count});
  final int count;
  @override
  String get type => 'birmingham.drawCards';
  @override
  Map<String, Object?> get payload => {'count': count};
}

class DiscardCardsCommand extends GameCommand {
  const DiscardCardsCommand({required super.playerId, required this.cardIds});
  final List<String> cardIds;
  @override
  String get type => 'birmingham.discardCards';
  @override
  Map<String, Object?> get payload => {'cardIds': cardIds};
}
```

Events:

```dart
class CardsDrawnEvent extends GameEvent {
  const CardsDrawnEvent({required this.sequence, required this.playerId, required this.cardIds});
  @override
  final int sequence;
  final String playerId;
  final List<String> cardIds;
  @override
  String get type => 'birmingham.cardsDrawn';
  @override
  Map<String, Object?> get payload => {'playerId': playerId, 'cardIds': cardIds};
}
```

and the same shape for `CardsDiscardedEvent` with type `birmingham.cardsDiscarded`.

Rules:

```dart
class DrawCardsRule implements Rule<DrawCardsCommand> {
  @override
  String get commandType => 'birmingham.drawCards';

  @override
  RuleResult validate(GameState state, DrawCardsCommand command) {
    final deckSize = state.zoneById('drawDeck')!.entities.length;
    if (deckSize < command.count) {
      return RuleResult.illegal('Draw deck only has $deckSize cards, cannot draw ${command.count}.');
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, DrawCardsCommand command) {
    final deck = state.zoneById('drawDeck')!;
    final drawn = deck.entities.reversed.take(command.count).map((card) => card.id).toList();
    return [CardsDrawnEvent(sequence: state.nextEventSequence, playerId: command.playerId, cardIds: drawn)];
  }
}
```

`DiscardCardsRule` validates against player hand map ids.

Reducers must move card maps between deck, player hand, and discard pile. Store hand entries as maps with the card id included:

```dart
Map<String, Object?> cardToHandMap(ZoneEntity card) => {'id': card.id, ...card.attributes};
```

- [ ] **Step 4: Register deck zones and rules**

In `BirminghamGame.newGame`, add:

```dart
zones: {
  'map': BoardData.seedMapZone(),
  'drawDeck': BoardData.seedDrawDeckZone(seed: seed),
  'discardPile': const Zone(id: 'discardPile', entities: [], attributes: {}),
},
```

Register `DrawCardsRule`, `DiscardCardsRule`, `CardsDrawnReducer`, and `CardsDiscardedReducer`.

- [ ] **Step 5: Export new deck API**

Add exports for all draw/discard command/event/rule/reducer files to `brass_birmingham.dart`.

- [ ] **Step 6: Verify and commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/deck_test.dart test/new_game_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/deck_test.dart packages/brass_birmingham/test/new_game_test.dart
git commit -m "feat(brass_birmingham): add seeded deck draw and discard actions"
```

---

### Task 4: Add Take Loan Action

**Files:**
- Create: `commands/take_loan_command.dart`
- Create: `events/loan_taken_event.dart`
- Create: `rules/take_loan_rule.dart`
- Create: `reducers/loan_taken_reducer.dart`
- Modify: `setup/birmingham_game.dart`
- Modify: `brass_birmingham.dart`
- Create: `test/take_loan_test.dart`

- [ ] **Step 1: Write tests**

Create `packages/brass_birmingham/test/take_loan_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('taking a loan adds money, lowers income, and counts as an action', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(game.state, const TakeLoanCommand(playerId: 'human'));

    final human = result.state.playerById('human')!;
    expect(result.isApplied, isTrue);
    expect(human.attributes['money'], 47);
    expect(human.attributes['income'], 7);
    expect(result.state.attributes['actionsTakenThisTurn'], 1);
    expect(result.events.single, isA<LoanTakenEvent>());
  });

  test('income does not drop below zero', () {
    final game = BirminghamGame.newGame(seed: 42);
    var state = game.state;
    for (var i = 0; i < 4; i++) {
      state = game.engine.apply(state, TakeLoanCommand(playerId: state.currentPlayerId)).state;
    }

    final human = state.playerById('human')!;
    expect(human.attributes['income'], 4);
  });

  test('rejects loan for missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(game.state, const TakeLoanCommand(playerId: 'missing'));

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });
}
```

- [ ] **Step 2: Implement command/event/rule/reducer**

Follow existing file pattern. `TakeLoanRule.validate` checks `state.playerById(command.playerId) != null`.

`LoanTakenReducer.apply` updates the matching player:

```dart
final money = player.attributes['money'] as int? ?? 0;
final income = player.attributes['income'] as int? ?? 0;
return player.copyWith(
  attributes: {
    ...player.attributes,
    'money': money + 30,
    'income': (income - 3).clamp(0, income),
  },
);
```

Then returns `state.copyWith(players: updatedPlayers, attributes: incrementActionCount(state))`.

- [ ] **Step 3: Register, export, verify, commit**

Register rule/reducer in `BirminghamGame.newGame`, export all four files, then run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/take_loan_test.dart test/birmingham_turn_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/take_loan_test.dart packages/brass_birmingham/test/birmingham_turn_test.dart
git commit -m "feat(brass_birmingham): add loan action"
```

---

### Task 5: Add Build Link Action

**Files:**
- Modify: `board_data.dart`
- Modify: `queries/board_queries.dart`
- Create: `commands/build_link_command.dart`
- Create: `events/link_built_event.dart`
- Create: `rules/build_link_rule.dart`
- Create: `reducers/link_built_reducer.dart`
- Modify: `setup/birmingham_game.dart`
- Modify: `brass_birmingham.dart`
- Create: `test/build_link_test.dart`
- Modify: `test/board_queries_test.dart`

- [ ] **Step 1: Write tests**

Create `test/build_link_test.dart` covering success, unknown link rejection, and occupied link rejection.

Expected assertions:

```dart
expect(BoardQueries.linkOwner(result.state.zoneById('map')!, 'birmingham-wolverhampton'), 'human');
expect(result.state.attributes['actionsTakenThisTurn'], 1);
expect(result.events.single, isA<LinkBuiltEvent>());
expect(result.rejectionReason, 'Link missing does not exist.');
expect(result.rejectionReason, 'Link birmingham-wolverhampton is already built.');
```

- [ ] **Step 2: Extend link seed data and queries**

In `BoardData.seedMapZone`, add `'builtByPlayerId': null` to each link map.

In `BoardQueries`, add:

```dart
static String? linkOwner(Zone mapZone, String linkId) {
  final link = links(mapZone).firstWhere((link) => link.id == linkId);
  return link.builtByPlayerId;
}
```

Extend `LinkData` with `builtByPlayerId` and parse it from attributes.

- [ ] **Step 3: Implement command/event/rule/reducer**

`BuildLinkCommand`: fields `playerId`, `linkId`, type `birmingham.buildLink`.

`BuildLinkRule.validate`:

```dart
final link = BoardQueries.links(mapZone).where((link) => link.id == command.linkId).firstOrNull;
if (link == null) return RuleResult.illegal('Link ${command.linkId} does not exist.');
if (link.builtByPlayerId != null) return RuleResult.illegal('Link ${command.linkId} is already built.');
return RuleResult.legal();
```

`LinkBuiltReducer.apply` rebuilds `map.attributes['links']`, setting `builtByPlayerId` for the target link, then increments action count.

- [ ] **Step 4: Register, export, verify, commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/build_link_test.dart test/board_queries_test.dart test/birmingham_turn_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/build_link_test.dart packages/brass_birmingham/test/board_queries_test.dart packages/brass_birmingham/test/birmingham_turn_test.dart
git commit -m "feat(brass_birmingham): add build link action"
```

---

### Task 6: Add Develop Action

**Files:**
- Create: `commands/develop_command.dart`
- Create: `events/slot_developed_event.dart`
- Create: `rules/develop_rule.dart`
- Create: `reducers/slot_developed_reducer.dart`
- Modify: `queries/board_queries.dart`
- Modify: `setup/birmingham_game.dart`
- Modify: `brass_birmingham.dart`
- Create: `test/develop_test.dart`

- [ ] **Step 1: Fix `SlotData.copyWith` null clearing**

Before implementing develop, change `SlotData.copyWith` to allow clearing nullable fields. Add a sentinel-based method or dedicated `clearOccupant()` method. Preferred minimal addition:

```dart
SlotData clearOccupant() {
  return SlotData(
    id: id,
    allowedIndustries: allowedIndustries,
    occupyingPlayerId: null,
    industryType: null,
    sold: false,
  );
}
```

If `sold` is not added yet, include it in Task 7 and keep this method ready.

- [ ] **Step 2: Write tests**

Create `develop_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('develop clears a player occupied slot and counts as an action', () {
    final game = BirminghamGame.newGame(seed: 42);
    final built = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
        industryType: IndustryType.cottonMill,
      ),
    );

    final developed = game.engine.apply(
      built.state,
      const DevelopCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
      ),
    );

    final city = developed.state.zoneById('map')!.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(city).firstWhere((slot) => slot.id == 'birmingham-cotton');

    expect(developed.isApplied, isTrue);
    expect(slot.occupyingPlayerId, isNull);
    expect(slot.industryType, isNull);
    expect(developed.state.attributes['actionsTakenThisTurn'], 0);
    expect(developed.state.currentPlayerId, 'automa');
  });

  test('rejects developing a slot not owned by the player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DevelopCommand(playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-cotton'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Slot birmingham-cotton is not occupied by player human.');
  });
}
```

- [ ] **Step 3: Implement command/event/rule/reducer**

`DevelopRule` validates city, slot, and ownership. `SlotDevelopedReducer` clears the target slot and increments action count.

- [ ] **Step 4: Register, export, verify, commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/develop_test.dart test/build_industry_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/develop_test.dart packages/brass_birmingham/test/build_industry_test.dart
git commit -m "feat(brass_birmingham): add develop action"
```

---

### Task 7: Add Sell Goods Action

**Files:**
- Modify: `board_data.dart`
- Modify: `queries/board_queries.dart`
- Modify: `reducers/industry_built_reducer.dart`
- Create: `commands/sell_goods_command.dart`
- Create: `events/goods_sold_event.dart`
- Create: `rules/sell_goods_rule.dart`
- Create: `reducers/goods_sold_reducer.dart`
- Modify: `setup/birmingham_game.dart`
- Modify: `brass_birmingham.dart`
- Create: `test/sell_goods_test.dart`

- [ ] **Step 1: Add sold field to slot data**

Extend `SlotData` with:

```dart
final bool sold;
```

Parse from attributes with default false:

```dart
sold: attributes['sold'] as bool? ?? false,
```

Include in `toAttributes`, `copyWith`, and `clearOccupant`. Add `sold: false` to each seed slot.

- [ ] **Step 2: Write tests**

Create `sell_goods_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('sell goods marks a sellable industry sold, scores points, and counts as an action', () {
    final game = BirminghamGame.newGame(seed: 42);
    final built = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
        industryType: IndustryType.cottonMill,
      ),
    );
    final sold = game.engine.apply(
      built.state,
      const SellGoodsCommand(playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-cotton'),
    );

    final human = sold.state.playerById('human')!;
    final city = sold.state.zoneById('map')!.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(city).firstWhere((slot) => slot.id == 'birmingham-cotton');

    expect(sold.isApplied, isTrue);
    expect(slot.sold, isTrue);
    expect(human.attributes['score'], 2);
    expect(sold.state.currentPlayerId, 'automa');
  });

  test('rejects selling a non-sellable industry', () {
    final game = BirminghamGame.newGame(seed: 42);
    final built = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-coal',
        industryType: IndustryType.coalMine,
      ),
    );
    final result = game.engine.apply(
      built.state,
      const SellGoodsCommand(playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-coal'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Slot birmingham-coal has no sellable goods.');
  });
}
```

- [ ] **Step 3: Implement command/event/rule/reducer**

Sellable types: `IndustryType.manufacturer`, `IndustryType.cottonMill`, `IndustryType.pottery`.

Score mapping:

```dart
int scoreFor(IndustryType type) => switch (type) {
  IndustryType.manufacturer => 3,
  IndustryType.cottonMill => 2,
  IndustryType.pottery => 2,
  _ => 0,
};
```

`GoodsSoldReducer` marks the slot sold, increments player score, and increments action count.

- [ ] **Step 4: Register, export, verify, commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/sell_goods_test.dart test/build_industry_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/sell_goods_test.dart packages/brass_birmingham/test/build_industry_test.dart
git commit -m "feat(brass_birmingham): add sell goods action"
```

---

### Task 8: Add Scout Action

**Files:**
- Create: `commands/scout_command.dart`
- Create: `events/scouted_event.dart`
- Create: `rules/scout_rule.dart`
- Create: `reducers/scouted_reducer.dart`
- Modify: `setup/birmingham_game.dart`
- Modify: `brass_birmingham.dart`
- Create: `test/scout_test.dart`

- [ ] **Step 1: Write tests**

Create `scout_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('scout discards exactly two cards, adds a wild card, and counts as an action', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(game.state, const DrawCardsCommand(playerId: 'human', count: 2));
    final hand = drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardIds = hand.cast<Map<String, Object?>>().map((card) => card['id']! as String).toList();

    final scouted = game.engine.apply(
      drawn.state,
      ScoutCommand(playerId: 'human', discardCardIds: cardIds),
    );

    final updatedHand = scouted.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final wildCards = updatedHand.cast<Map<String, Object?>>().where((card) => card['kind'] == 'wild');

    expect(scouted.isApplied, isTrue);
    expect(updatedHand, hasLength(1));
    expect(wildCards, hasLength(1));
    expect(scouted.state.zoneById('discardPile')!.entities, hasLength(2));
    expect(scouted.state.attributes['actionsTakenThisTurn'], 1);
  });

  test('rejects scout unless exactly two cards are discarded', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const ScoutCommand(playerId: 'human', discardCardIds: []),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Scout requires discarding exactly 2 cards.');
  });
}
```

- [ ] **Step 2: Implement command/event/rule/reducer**

`ScoutRule.validate` checks exactly two cards and hand ownership.

`ScoutedReducer` removes discarded hand maps, appends them as `ZoneEntity`s to `discardPile`, then adds a wild card map to hand:

```dart
final wildCard = {'id': 'wild-scout-${event.sequence}', 'kind': 'wild'};
```

This is deterministic because the event sequence determines the generated id.

- [ ] **Step 3: Register, export, verify, commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/scout_test.dart test/deck_test.dart test/birmingham_turn_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test/scout_test.dart packages/brass_birmingham/test/deck_test.dart packages/brass_birmingham/test/birmingham_turn_test.dart
git commit -m "feat(brass_birmingham): add scout action"
```

---

### Task 9: Add Minimal Mautoma Policy

**Files:**
- Create: `packages/brass_birmingham/lib/src/mautoma/mautoma_policy.dart`
- Create: `packages/brass_birmingham/lib/src/mautoma/first_legal_mautoma_policy.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Create: `packages/brass_birmingham/test/mautoma_policy_test.dart`

- [ ] **Step 1: Write tests**

Create `mautoma_policy_test.dart`:

```dart
import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('first legal Mautoma policy returns a command that can be applied', () {
    final game = BirminghamGame.newGame(seed: 42);
    final state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    final command = policy.chooseCommand(state);
    expect(command, isNotNull);

    final result = game.engine.apply(state, command!);
    expect(result.isApplied, isTrue);
    expect(result.events, isNotEmpty);
  });

  test('first legal Mautoma policy returns null when every slot is occupied', () {
    final game = BirminghamGame.newGame(seed: 42);
    var state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    while (true) {
      final command = policy.chooseCommand(state);
      if (command == null) {
        break;
      }
      state = game.engine.apply(state, command).state.copyWith(currentPlayerId: 'automa');
    }

    expect(policy.chooseCommand(state), isNull);
  });
}
```

- [ ] **Step 2: Implement policy interface**

`mautoma_policy.dart`:

```dart
import 'package:game_core/game_core.dart';

abstract class MautomaPolicy {
  const MautomaPolicy();

  GameCommand? chooseCommand(GameState state);
}
```

- [ ] **Step 3: Implement first legal policy**

`first_legal_mautoma_policy.dart`:

```dart
import '../commands/build_industry_command.dart';
import '../industry_type.dart';
import '../queries/board_queries.dart';
import 'mautoma_policy.dart';

class FirstLegalMautomaPolicy extends MautomaPolicy {
  const FirstLegalMautomaPolicy();

  @override
  BuildIndustryCommand? chooseCommand(GameState state) {
    final mapZone = state.zoneById('map')!;
    for (final city in mapZone.entities) {
      for (final slot in BoardQueries.citySlots(city)) {
        if (!slot.isEmpty) {
          continue;
        }
        final industryType = slot.allowedIndustries.firstOrNull;
        if (industryType == null) {
          continue;
        }
        return BuildIndustryCommand(
          playerId: state.currentPlayerId,
          cityId: city.id,
          slotId: slot.id,
          industryType: industryType,
        );
      }
    }
    return null;
  }
}
```

Import `package:collection/collection.dart` and `package:game_core/game_core.dart` at the top.

- [ ] **Step 4: Export, verify, commit**

Run:

```bash
cd packages/brass_birmingham
dart format lib test
dart analyze
dart test test/mautoma_policy_test.dart
```

Commit:

```bash
git add packages/brass_birmingham/lib/src/mautoma packages/brass_birmingham/lib/brass_birmingham.dart packages/brass_birmingham/test/mautoma_policy_test.dart
git commit -m "feat(brass_birmingham): add minimal Mautoma policy"
```

---

### Task 10: Final Assembly and Full Verification

**Files:**
- Modify: `packages/brass_birmingham/lib/src/setup/birmingham_game.dart`
- Modify: `packages/brass_birmingham/lib/brass_birmingham.dart`
- Modify: `packages/brass_birmingham/test/new_game_test.dart`
- Modify: `packages/brass_birmingham/test/birmingham_turn_test.dart`
- Possibly modify: `README.md`

- [ ] **Step 1: Ensure all rules and reducers are registered exactly once**

Final `GameEngine` setup should include:

```dart
rules: [
  BuildIndustryRule(),
  BuildLinkRule(),
  DevelopRule(),
  DiscardCardsRule(),
  DrawCardsRule(),
  ScoutRule(),
  SellGoodsRule(),
  TakeLoanRule(),
],
reducers: [
  IndustryBuiltReducer(),
  LinkBuiltReducer(),
  SlotDevelopedReducer(),
  CardsDiscardedReducer(),
  CardsDrawnReducer(),
  ScoutedReducer(),
  GoodsSoldReducer(),
  LoanTakenReducer(),
],
```

- [ ] **Step 2: Add integration test for a short command sequence**

Extend `new_game_test.dart` or create `game_loop_test.dart`:

```dart
test('short command sequence advances through human and automa turns', () {
  final game = BirminghamGame.newGame(seed: 42);

  final humanLoan = game.engine.apply(game.state, const TakeLoanCommand(playerId: 'human'));
  final humanBuild = game.engine.apply(
    humanLoan.state,
    const BuildIndustryCommand(
      playerId: 'human',
      cityId: 'birmingham',
      slotId: 'birmingham-cotton',
      industryType: IndustryType.cottonMill,
    ),
  );

  expect(humanBuild.state.currentPlayerId, 'automa');
  expect(humanBuild.state.attributes['actionsTakenThisTurn'], 0);

  final automaLoan = game.engine.apply(humanBuild.state, const TakeLoanCommand(playerId: 'automa'));
  final automaLink = game.engine.apply(
    automaLoan.state,
    const BuildLinkCommand(playerId: 'automa', linkId: 'birmingham-wolverhampton'),
  );

  expect(automaLink.state.currentPlayerId, 'human');
  expect(automaLink.state.turnNumber, 3);
});
```

- [ ] **Step 3: Run full verification**

Run:

```bash
cd packages/game_core
dart format --set-exit-if-changed lib test
dart analyze
dart test

cd ../brass_birmingham
dart format --set-exit-if-changed lib test
dart analyze
dart test

cd ../..
flutter analyze
flutter test
```

Expected: all analyzers clean and all tests pass.

- [ ] **Step 4: Commit final assembly**

```bash
git add packages/brass_birmingham/lib packages/brass_birmingham/test README.md
git commit -m "test(brass_birmingham): verify short API-driven game sequence"
```

---

## Self-Review

**Spec coverage:**
- `TurnStructure.advanceTurn` and engine auto-advance: Task 1.
- Birmingham two-action turn structure and action count: Task 2.
- Deck zones, seed shuffle, draw/discard commands: Task 3.
- Loan, build link, develop, sell goods, scout: Tasks 4-8.
- Mautoma policy skeleton: Task 9.
- API-level integration and full verification: Task 10.

**Placeholder scan:**
- No `TBD`/`TODO` placeholders. Each task names concrete files, commands, expected outcomes, and implementation shapes.

**Type consistency:**
- Command type strings use `birmingham.*` consistently.
- `actionsTakenThisTurn` is shared via `action_counter.dart`.
- Deck zones use `drawDeck` and `discardPile` consistently.
- Hand entries are maps with an `id` key so discard validation can operate without UI.
