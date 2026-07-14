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
    final slot = BoardQueries.citySlots(
      city,
    ).firstWhere((slot) => slot.id == 'birmingham-cotton');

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
      const DevelopCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
      ),
    );

    expect(result.isRejected, isTrue);
    expect(
      result.rejectionReason,
      'Slot birmingham-cotton is not occupied by player human.',
    );
  });

  test('rejects developing for a missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DevelopCommand(
        playerId: 'missing',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
      ),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });

  test('rejects developing an unknown city', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DevelopCommand(
        playerId: 'human',
        cityId: 'nowhere',
        slotId: 'birmingham-cotton',
      ),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'City nowhere does not exist.');
  });

  test('rejects developing an unknown slot', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DevelopCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'no-such-slot',
      ),
    );

    expect(result.isRejected, isTrue);
    expect(
      result.rejectionReason,
      'Slot no-such-slot does not exist in city birmingham.',
    );
  });
}
