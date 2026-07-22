import 'package:game_core/game_core.dart';

import '../events/scouted_event.dart';
import '../utils/action_counter.dart';

class ScoutedReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is ScoutedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final scouted = event as ScoutedEvent;
    final player = state.playerById(scouted.playerId)!;
    final discardPile = state.zoneById('discardPile')!;

    final discardedIds = scouted.discardCardIds.toSet();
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

    final wildCard = {'id': 'wild-scout-${scouted.sequence}', 'kind': 'wild'};
    final updatedHand = [...remainingHand, wildCard];

    final updatedPlayer = player.copyWith(
      attributes: {...player.attributes, 'hand': updatedHand},
    );

    return state.copyWith(
      zones: {...state.zones, 'discardPile': updatedDiscardPile},
      players: [
        for (final p in state.players)
          if (p.id == updatedPlayer.id) updatedPlayer else p,
      ],
      attributes: incrementActionCount(state),
    );
  }
}
