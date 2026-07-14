import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/develop_command.dart';
import '../events/slot_developed_event.dart';
import '../queries/board_queries.dart';

class DevelopRule implements Rule<DevelopCommand> {
  @override
  String get commandType => 'birmingham.develop';

  @override
  RuleResult validate(GameState state, DevelopCommand command) {
    if (state.playerById(command.playerId) == null) {
      return RuleResult.illegal('Player ${command.playerId} does not exist.');
    }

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

    if (slot.occupyingPlayerId != command.playerId) {
      return RuleResult.illegal(
        'Slot ${command.slotId} is not occupied by player ${command.playerId}.',
      );
    }

    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, DevelopCommand command) {
    return [
      SlotDevelopedEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cityId: command.cityId,
        slotId: command.slotId,
      ),
    ];
  }
}
