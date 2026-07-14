import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test(
      'two applied actions advance from human to automa and reset action count',
      () {
    final game = BirminghamGame.newGame(seed: 42);

    final first = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );
    expect(first.isApplied, isTrue);
    expect(first.state.currentPlayerId, 'human');
    expect(first.state.attributes['actionsTakenThisTurn'], 1);

    final second = game.engine.apply(
      first.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-2',
        industryType: IndustryType.brewery,
      ),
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
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'nowhere',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isRejected, isTrue);
    expect(result.state.currentPlayerId, 'human');
    expect(result.state.turnNumber, 1);
    expect(result.state.attributes['actionsTakenThisTurn'], 0);
  });
}
