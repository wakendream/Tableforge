import 'package:game_core/game_core.dart';

import '../events/cards_drawn_event.dart';

/// Converts a deck [ZoneEntity] into the plain-map shape stored in a
/// player's `hand` attribute list. Kept top-level (not private) so other
/// reducers, such as a future scout reducer, can reuse it.
Map<String, Object?> cardToHandMap(ZoneEntity card) => {
      'id': card.id,
      ...card.attributes,
    };

class CardsDrawnReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is CardsDrawnEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final drawn = event as CardsDrawnEvent;
    final deck = state.zoneById('drawDeck')!;
    final player = state.playerById(drawn.playerId)!;

    final drawnIds = <String>{};
    final orderedDrawnIds = [
      for (final id in drawn.cardIds)
        if (drawnIds.add(id)) id,
    ];
    final cardsById = {for (final card in deck.entities) card.id: card};
    final drawnCards = orderedDrawnIds.map((id) => cardsById[id]!).toList();
    final remainingCards =
        deck.entities.where((card) => !drawnIds.contains(card.id)).toList();

    final updatedDeck = deck.copyWith(entities: remainingCards);

    final hand = (player.attributes['hand'] as List? ?? const [])
        .cast<Map<String, Object?>>();
    final updatedHand = [
      ...hand,
      ...drawnCards.map(cardToHandMap),
    ];
    final updatedPlayer = player.copyWith(
      attributes: {...player.attributes, 'hand': updatedHand},
    );

    return state.copyWith(
      zones: {...state.zones, 'drawDeck': updatedDeck},
      players: [
        for (final p in state.players)
          if (p.id == updatedPlayer.id) updatedPlayer else p,
      ],
    );
  }
}
