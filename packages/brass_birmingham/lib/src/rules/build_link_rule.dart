import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/build_link_command.dart';
import '../events/link_built_event.dart';
import '../queries/board_queries.dart';

class BuildLinkRule implements Rule<BuildLinkCommand> {
  @override
  String get commandType => 'birmingham.buildLink';

  @override
  RuleResult validate(GameState state, BuildLinkCommand command) {
    if (state.playerById(command.playerId) == null) {
      return RuleResult.illegal('Player ${command.playerId} does not exist.');
    }

    final mapZone = state.zoneById('map')!;
    final link = BoardQueries.links(mapZone)
        .where((link) => link.id == command.linkId)
        .firstOrNull;
    if (link == null) {
      return RuleResult.illegal('Link ${command.linkId} does not exist.');
    }
    if (link.builtByPlayerId != null) {
      return RuleResult.illegal('Link ${command.linkId} is already built.');
    }

    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, BuildLinkCommand command) {
    return [
      LinkBuiltEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        linkId: command.linkId,
      ),
    ];
  }
}
