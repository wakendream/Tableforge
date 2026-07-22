import 'package:game_core/game_core.dart';

import '../events/industry_built_event.dart';
import '../queries/board_queries.dart';
import '../utils/action_counter.dart';

class IndustryBuiltReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is IndustryBuiltEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final built = event as IndustryBuiltEvent;
    final mapZone = state.zoneById('map')!;
    final city = mapZone.entityById(built.cityId)!;

    final updatedSlots = BoardQueries.citySlots(city).map((slot) {
      if (slot.id != built.slotId) {
        return slot;
      }
      return slot.copyWith(
        occupyingPlayerId: built.playerId,
        industryType: built.industryType,
        sold: false,
      );
    }).toList();

    final updatedCity = BoardQueries.withSlots(city, updatedSlots);
    final updatedZone = mapZone.replaceEntity(updatedCity);

    return state.copyWith(
      zones: {...state.zones, 'map': updatedZone},
      attributes: incrementActionCount(state),
    );
  }
}
