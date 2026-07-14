import 'package:game_core/game_core.dart';

import '../events/cards_discarded_event.dart';

class CardsDiscardedReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is CardsDiscardedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final discarded = event as CardsDiscardedEvent;
    final player = state.playerById(discarded.playerId)!;
    final discardPile = state.zoneById('discardPile')!;

    final discardedIds = discarded.cardIds.toSet();
    final hand = (player.attributes['hand'] as List? ?? const [])
        .cast<Map<String, Object?>>();

    final discardedCards = hand
        .where((card) => discardedIds.contains(card['id'] as String?))
        .toList();
    final remainingHand = hand
        .where((card) => !discardedIds.contains(card['id'] as String?))
        .toList();

    final discardedEntities = discardedCards.map((card) {
      final attributes = {...card}..remove('id');
      return ZoneEntity(id: card['id']! as String, attributes: attributes);
    }).toList();

    final updatedDiscardPile = discardPile.copyWith(
      entities: [...discardPile.entities, ...discardedEntities],
    );
    final updatedPlayer = player.copyWith(
      attributes: {...player.attributes, 'hand': remainingHand},
    );

    return state.copyWith(
      zones: {...state.zones, 'discardPile': updatedDiscardPile},
      players: [
        for (final p in state.players)
          if (p.id == updatedPlayer.id) updatedPlayer else p,
      ],
    );
  }
}
