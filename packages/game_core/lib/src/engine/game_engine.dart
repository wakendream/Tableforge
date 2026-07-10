import '../domain/commands.dart';
import '../domain/enums.dart';
import '../domain/events.dart';
import '../domain/game_state.dart';

class GameEngine {
  const GameEngine();

  CommandResult apply(GameState state, GameCommand command) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: 'Unsupported command: ${command.runtimeType}',
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: state.copyWith(
        events: [...state.events, event],
        nextEventSequence: state.nextEventSequence + 1,
      ),
      events: [event],
      rejectionReason: event.reason,
    );
  }
}
