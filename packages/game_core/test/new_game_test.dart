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
