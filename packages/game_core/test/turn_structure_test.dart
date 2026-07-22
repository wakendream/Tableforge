import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

import 'fakes/counting_game.dart';

void main() {
  test('SinglePlayerTurnStructure always keeps the same current player', () {
    final state = createCountingGameState();
    final turnStructure = SinglePlayerTurnStructure();

    expect(turnStructure.nextPlayerId(state), 'player-1');
    expect(turnStructure.isTurnComplete(state), isTrue);

    final advanced = turnStructure.advanceTurn(state);
    expect(advanced.currentPlayerId, 'player-1');
    expect(advanced.turnNumber, state.turnNumber + 1);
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
