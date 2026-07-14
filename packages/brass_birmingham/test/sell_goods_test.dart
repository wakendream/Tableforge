import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test(
      'sell goods marks a sellable industry sold, scores points, and counts as an action',
      () {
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
      const SellGoodsCommand(
          playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-cotton'),
    );

    final human = sold.state.playerById('human')!;
    final city = sold.state.zoneById('map')!.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(city)
        .firstWhere((slot) => slot.id == 'birmingham-cotton');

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
      const SellGoodsCommand(
          playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-coal'),
    );

    expect(result.isRejected, isTrue);
    expect(
        result.rejectionReason, 'Slot birmingham-coal has no sellable goods.');
  });

  test('rejects selling an already sold slot', () {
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
      const SellGoodsCommand(
          playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-cotton'),
    );
    final result = game.engine.apply(
      sold.state,
      const SellGoodsCommand(
          playerId: 'automa',
          cityId: 'birmingham',
          slotId: 'birmingham-cotton'),
    );

    expect(result.isRejected, isTrue);
    expect(
      result.rejectionReason,
      anyOf(
        'Slot birmingham-cotton is not occupied by player automa.',
        'Slot birmingham-cotton has already been sold.',
      ),
    );
  });

  test('rejects selling a slot not owned by the player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const SellGoodsCommand(
          playerId: 'human', cityId: 'birmingham', slotId: 'birmingham-cotton'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason,
        'Slot birmingham-cotton is not occupied by player human.');
  });

  test('rejects selling for a missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const SellGoodsCommand(
          playerId: 'missing',
          cityId: 'birmingham',
          slotId: 'birmingham-cotton'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });

  test('rejects selling an unknown city', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const SellGoodsCommand(
          playerId: 'human', cityId: 'nowhere', slotId: 'birmingham-cotton'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'City nowhere does not exist.');
  });

  test('rejects selling an unknown slot', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const SellGoodsCommand(
          playerId: 'human', cityId: 'birmingham', slotId: 'no-such-slot'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason,
        'Slot no-such-slot does not exist in city birmingham.');
  });
}
