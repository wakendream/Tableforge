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
        PlayerState(
            id: 'automa', name: 'Automa', kind: 'automa', attributes: {}),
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
