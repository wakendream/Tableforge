import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/build_industry_command.dart';
import '../queries/board_queries.dart';
import 'mautoma_policy.dart';

class FirstLegalMautomaPolicy extends MautomaPolicy {
  const FirstLegalMautomaPolicy();

  @override
  BuildIndustryCommand? chooseCommand(GameState state) {
    final mapZone = state.zoneById('map')!;
    for (final city in mapZone.entities) {
      for (final slot in BoardQueries.citySlots(city)) {
        if (!slot.isEmpty) {
          continue;
        }
        final industryType = slot.allowedIndustries.firstOrNull;
        if (industryType == null) {
          continue;
        }
        return BuildIndustryCommand(
          playerId: state.currentPlayerId,
          cityId: city.id,
          slotId: slot.id,
          industryType: industryType,
        );
      }
    }
    return null;
  }
}
