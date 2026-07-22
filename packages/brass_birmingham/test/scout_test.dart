import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test(
      'scout discards exactly two cards, adds a wild card, and counts as an action',
      () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 2),
    );
    final hand =
        drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardIds = hand
        .cast<Map<String, Object?>>()
        .map((card) => card['id']! as String)
        .toList();

    final scouted = game.engine.apply(
      drawn.state,
      ScoutCommand(playerId: 'human', discardCardIds: cardIds),
    );

    final updatedHand =
        scouted.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final wildCards = updatedHand
        .cast<Map<String, Object?>>()
        .where((card) => card['kind'] == 'wild');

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
    expect(
        result.rejectionReason, 'Scout requires discarding exactly 2 cards.');
  });

  test('rejects scout for a missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const ScoutCommand(playerId: 'missing', discardCardIds: ['a', 'b']),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });

  test('rejects scout with duplicate discard ids', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 1),
    );
    final hand =
        drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardId = (hand.cast<Map<String, Object?>>().first)['id']! as String;

    final result = game.engine.apply(
      drawn.state,
      ScoutCommand(playerId: 'human', discardCardIds: [cardId, cardId]),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Card $cardId is listed more than once.');
  });

  test('rejects scout with a card not in hand', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const ScoutCommand(
          playerId: 'human', discardCardIds: ['missing-1', 'missing-2']),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Card missing-1 is not in hand.');
  });

  test('scouted event keeps its own discard card id snapshot', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 2),
    );
    final hand =
        drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardIds = hand
        .cast<Map<String, Object?>>()
        .map((card) => card['id']! as String)
        .toList();
    final command = ScoutCommand(
      playerId: 'human',
      discardCardIds: [cardIds[0], cardIds[1]],
    );

    final result = game.engine.apply(drawn.state, command);
    command.discardCardIds.add('mutated-card');

    final event = result.events.single as ScoutedEvent;
    expect(event.discardCardIds, [cardIds[0], cardIds[1]]);
  });
}
