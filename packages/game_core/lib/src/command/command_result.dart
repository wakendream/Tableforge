// packages/game_core/lib/src/command/command_result.dart
import '../event/game_event.dart';
import '../state/game_state.dart';

enum CommandResultStatus {
  applied,
  rejected,
}

/// The outcome of [GameEngine.apply]: either the command was applied
/// (state advanced, events produced) or rejected (state may still have
/// advanced only to record a [CommandRejectedEvent], events explains why).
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
  bool get isRejected => status == CommandResultStatus.rejected;
}
