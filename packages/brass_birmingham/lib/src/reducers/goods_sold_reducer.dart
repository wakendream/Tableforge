import 'package:game_core/game_core.dart';

import '../events/goods_sold_event.dart';
import '../industry_type.dart';
import '../queries/board_queries.dart';
import '../utils/action_counter.dart';

class GoodsSoldReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is GoodsSoldEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final sold = event as GoodsSoldEvent;
    final mapZone = state.zoneById('map')!;
    final city = mapZone.entityById(sold.cityId)!;

    final citySlots = BoardQueries.citySlots(city);
    final slot = citySlots.firstWhere((slot) => slot.id == sold.slotId);

    final updatedSlots = citySlots.map((slot) {
      if (slot.id != sold.slotId) {
        return slot;
      }
      return slot.copyWith(sold: true);
    }).toList();

    final updatedCity = BoardQueries.withSlots(city, updatedSlots);
    final updatedZone = mapZone.replaceEntity(updatedCity);

    final player = state.playerById(sold.playerId)!;
    final score = player.attributes['score'] as int? ?? 0;
    final updatedPlayer = player.copyWith(
      attributes: {
        ...player.attributes,
        'score': score + _scoreFor(slot.industryType!),
      },
    );

    final updatedPlayers = state.players
        .map((p) => p.id == sold.playerId ? updatedPlayer : p)
        .toList();

    return state.copyWith(
      zones: {...state.zones, 'map': updatedZone},
      players: updatedPlayers,
      attributes: incrementActionCount(state),
    );
  }
}

int _scoreFor(IndustryType type) => switch (type) {
      IndustryType.manufacturer => 3,
      IndustryType.cottonMill => 2,
      IndustryType.pottery => 2,
      _ => 0,
    };
