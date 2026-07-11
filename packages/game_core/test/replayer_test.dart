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
      liveState = engine
          .apply(liveState, const IncrementCommand(playerId: 'player-1'))
          .state;
    }

    final replayer = Replayer(reducers: [IncrementReducer()]);
    final replayedState = replayer.replay(initialState, liveState.events);

    final liveCounter = liveState.zoneById('counter')!.entityById('value')!;
    final replayedCounter =
        replayedState.zoneById('counter')!.entityById('value')!;
    expect(
        replayedCounter.attributes['count'], liveCounter.attributes['count']);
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
