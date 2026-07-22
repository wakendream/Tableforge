import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('same seed creates the same draw deck order', () {
    final first = BirminghamGame.newGame(seed: 42).state.zoneById('drawDeck')!;
    final second = BirminghamGame.newGame(seed: 42).state.zoneById('drawDeck')!;

    expect(first.entities.map((card) => card.id),
        second.entities.map((card) => card.id));
  });

  test('different seeds can create a different draw deck order', () {
    final first = BirminghamGame.newGame(seed: 1).state.zoneById('drawDeck')!;
    final second = BirminghamGame.newGame(seed: 2).state.zoneById('drawDeck')!;

    expect(first.entities.map((card) => card.id),
        isNot(second.entities.map((card) => card.id)));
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

  test('drawn cards preserve declared draw order in hand', () {
    final game = BirminghamGame.newGame(seed: 42);
    final originalDeck = game.state.zoneById('drawDeck')!.entities;
    final expectedOrder =
        originalDeck.reversed.take(3).map((c) => c.id).toList();

    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 3),
    );

    final hand =
        result.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final handIds = hand
        .cast<Map<String, Object?>>()
        .map((c) => c['id'] as String)
        .toList();

    expect(handIds, expectedOrder);
  });

  test('duplicate drawn event ids only move one physical card to hand', () {
    final game = BirminghamGame.newGame(seed: 42);
    final originalDeck = game.state.zoneById('drawDeck')!.entities;
    final cardId = originalDeck.last.id;

    final reducer = CardsDrawnReducer();
    final replayed = reducer.apply(
      game.state,
      CardsDrawnEvent(
        sequence: game.state.nextEventSequence,
        playerId: 'human',
        cardIds: [cardId, cardId],
      ),
    );

    final hand =
        replayed.playerById('human')!.attributes['hand']! as List<Object?>;
    final handIds = hand
        .cast<Map<String, Object?>>()
        .map((card) => card['id'] as String)
        .toList();
    final remainingDeckIds =
        replayed.zoneById('drawDeck')!.entities.map((card) => card.id);

    expect(handIds, [cardId]);
    expect(remainingDeckIds, isNot(contains(cardId)));
  });

  test('rejects drawing more cards than the deck contains', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 99),
    );

    expect(result.isRejected, isTrue);
    expect(
        result.rejectionReason, 'Draw deck only has 8 cards, cannot draw 99.');
  });

  test('discard cards moves cards from hand to discardPile', () {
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

  test('rejects drawing a negative number of cards', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: -1),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Cannot draw a negative number of cards.');
  });

  test('rejects drawing for a player that does not exist', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'ghost', count: 1),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player ghost does not exist.');
  });

  test('rejects discarding for a player that does not exist', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const DiscardCardsCommand(playerId: 'ghost', cardIds: []),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player ghost does not exist.');
  });

  test('discarded event keeps its own card id snapshot', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 1),
    );
    final hand =
        drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardId = hand.cast<Map<String, Object?>>().first['id']! as String;
    final command = DiscardCardsCommand(
      playerId: 'human',
      cardIds: [cardId],
    );

    final result = game.engine.apply(drawn.state, command);
    command.cardIds.add('mutated-card');

    final event = result.events.single as CardsDiscardedEvent;
    expect(event.cardIds, [cardId]);
  });

  test('rejects discarding the same card id listed more than once', () {
    final game = BirminghamGame.newGame(seed: 42);
    final drawn = game.engine.apply(
      game.state,
      const DrawCardsCommand(playerId: 'human', count: 1),
    );
    final hand =
        drawn.state.playerById('human')!.attributes['hand']! as List<Object?>;
    final cardId = hand.cast<Map<String, Object?>>().first['id']! as String;

    final result = game.engine.apply(
      drawn.state,
      DiscardCardsCommand(playerId: 'human', cardIds: [cardId, cardId]),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Card $cardId is listed more than once.');
  });
}
