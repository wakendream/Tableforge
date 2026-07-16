import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

import 'fakes/counting_game.dart';
import 'fakes/turn_advance_ordering_game.dart';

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

    final result =
        engine.apply(state, const IncrementCommand(playerId: 'player-1'));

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

    final result =
        engine.apply(state, const IncrementCommand(playerId: 'player-1'));

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Unknown command type: counting.increment');
    expect(result.events.single, isA<CommandRejectedEvent>());
  });

  test('rejects an illegal command via Rule.validate', () {
    final engine = buildEngine();
    var state = createCountingGameState();
    for (var i = 0; i < 3; i++) {
      state = engine
          .apply(state, const IncrementCommand(playerId: 'player-1'))
          .state;
    }

    final result =
        engine.apply(state, const IncrementCommand(playerId: 'player-1'));

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'Counter already reached the limit.');
  });

  test('marks isEnded true once an end condition is met', () {
    final engine = buildEngine();
    var state = createCountingGameState();
    for (var i = 0; i < 3; i++) {
      final result =
          engine.apply(state, const IncrementCommand(playerId: 'player-1'));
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

  test('rejects a command from a player whose turn it is not', () {
    final engine = buildEngine();
    final state = createCountingGameState().copyWith(
      players: const [
        PlayerState(
            id: 'player-1', name: 'Player 1', kind: 'human', attributes: {}),
        PlayerState(
            id: 'player-2', name: 'Player 2', kind: 'human', attributes: {}),
      ],
    );

    final result =
        engine.apply(state, const IncrementCommand(playerId: 'player-2'));

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, "It is player-1's turn, not player-2's.");
    expect(result.state.turnNumber, state.turnNumber);
    expect(result.state.currentPlayerId, state.currentPlayerId);
  });

  test('rejects a command from a missing player before turn ownership', () {
    final engine = buildEngine();
    final state = createCountingGameState();

    final result = engine.apply(
      state,
      const IncrementCommand(playerId: 'missing-player'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing-player does not exist.');
    expect(result.state.turnNumber, state.turnNumber);
    expect(result.state.currentPlayerId, state.currentPlayerId);
  });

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

  test('does not advance the turn after the state has ended', () {
    final engine = GameEngine(
      rules: [FlipFlagRule()],
      reducers: [FlipFlagReducer()],
      turnStructure: FlagResettingTurnStructure(),
      endConditions: [FlagIsTrueCondition()],
    );
    final state = createTurnAdvanceOrderingGameState();

    final result = engine.apply(
      state,
      const FlipFlagCommand(playerId: 'player-1'),
    );

    expect(result.isApplied, isTrue);
    expect(result.state.isEnded, isTrue);
    expect(result.state.turnNumber, 1);
    expect(
      result.state.zoneById('flags')!.entityById('switch')!.attributes['flag'],
      isTrue,
    );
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

  test(
      'checks end conditions before the turn-advance side effects that '
      'could hide them', () {
    final engine = GameEngine(
      rules: [FlipFlagRule()],
      reducers: [FlipFlagReducer()],
      turnStructure: FlagResettingTurnStructure(),
      endConditions: [FlagIsTrueCondition()],
    );
    final state = createTurnAdvanceOrderingGameState();

    final result =
        engine.apply(state, const FlipFlagCommand(playerId: 'player-1'));

    expect(result.isApplied, isTrue);
    expect(result.state.isEnded, isTrue);
  });
}
