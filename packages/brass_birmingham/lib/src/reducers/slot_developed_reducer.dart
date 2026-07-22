import 'package:game_core/game_core.dart';

import '../events/slot_developed_event.dart';
import '../queries/board_queries.dart';
import '../utils/action_counter.dart';

class SlotDevelopedReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is SlotDevelopedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final developed = event as SlotDevelopedEvent;
    final mapZone = state.zoneById('map')!;
    final city = mapZone.entityById(developed.cityId)!;

    final updatedSlots = BoardQueries.citySlots(city).map((slot) {
      if (slot.id != developed.slotId) {
        return slot;
      }
      return slot.clearOccupant();
    }).toList();

    final updatedCity = BoardQueries.withSlots(city, updatedSlots);
    final updatedZone = mapZone.replaceEntity(updatedCity);

    return state.copyWith(
      zones: {...state.zones, 'map': updatedZone},
      attributes: incrementActionCount(state),
    );
  }
}
