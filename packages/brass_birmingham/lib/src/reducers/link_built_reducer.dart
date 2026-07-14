import 'package:game_core/game_core.dart';

import '../events/link_built_event.dart';
import '../queries/board_queries.dart';
import '../utils/action_counter.dart';

class LinkBuiltReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is LinkBuiltEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final built = event as LinkBuiltEvent;
    final mapZone = state.zoneById('map')!;

    final updatedLinks = BoardQueries.links(mapZone).map((link) {
      if (link.id != built.linkId) {
        return link;
      }
      return link.copyWith(builtByPlayerId: built.playerId);
    }).toList();

    final updatedZone = BoardQueries.withLinks(mapZone, updatedLinks);

    return state.copyWith(
      zones: {...state.zones, 'map': updatedZone},
      attributes: incrementActionCount(state),
    );
  }
}
