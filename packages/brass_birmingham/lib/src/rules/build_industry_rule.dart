import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/build_industry_command.dart';
import '../events/industry_built_event.dart';
import '../queries/board_queries.dart';

class BuildIndustryRule implements Rule<BuildIndustryCommand> {
  @override
  String get commandType => 'birmingham.buildIndustry';

  @override
  RuleResult validate(GameState state, BuildIndustryCommand command) {
    final city = state.zoneById('map')!.entityById(command.cityId);
    if (city == null) {
      return RuleResult.illegal('City ${command.cityId} does not exist.');
    }

    final slot = BoardQueries.citySlots(city)
        .where((slot) => slot.id == command.slotId)
        .firstOrNull;
    if (slot == null) {
      return RuleResult.illegal(
        'Slot ${command.slotId} does not exist in city ${command.cityId}.',
      );
    }

    if (!slot.isEmpty) {
      return RuleResult.illegal('Slot ${command.slotId} is already occupied.');
    }

    if (!slot.allowedIndustries.contains(command.industryType)) {
      return RuleResult.illegal(
        'Slot ${command.slotId} does not allow ${command.industryType.name}.',
      );
    }

    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, BuildIndustryCommand command) {
    return [
      IndustryBuiltEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cityId: command.cityId,
        slotId: command.slotId,
        industryType: command.industryType,
      ),
    ];
  }
}
