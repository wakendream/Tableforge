import 'enums.dart';
import 'events.dart';
import 'game_state.dart';

sealed class GameCommand {
  const GameCommand({required this.playerId});

  final String playerId;
}

class BuildIndustryCommand extends GameCommand {
  const BuildIndustryCommand({
    required super.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  final String cityId;
  final String slotId;
  final IndustryType industryType;
}

class CommandResult {
  const CommandResult({
    required this.status,
    required this.state,
    required this.events,
    this.rejectionReason,
  });

  final CommandResultStatus status;
  final GameState state;
  final List<GameEvent> events;
  final String? rejectionReason;

  bool get isApplied => status == CommandResultStatus.applied;
}
