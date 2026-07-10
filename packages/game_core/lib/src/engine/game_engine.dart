import '../domain/commands.dart';
import '../domain/enums.dart';
import '../domain/events.dart';
import '../domain/game_state.dart';

class GameEngine {
  const GameEngine();

  CommandResult apply(GameState state, GameCommand command) {
    return switch (command) {
      BuildIndustryCommand() => _buildIndustry(state, command),
    };
  }

  CommandResult _buildIndustry(GameState state, BuildIndustryCommand command) {
    final city = state.board.cityById(command.cityId);
    final slot = city.slots.firstWhere((slot) => slot.id == command.slotId);

    if (!slot.isEmpty) {
      return _reject(state, 'Slot ${command.slotId} is already occupied.');
    }

    if (!slot.allowedIndustries.contains(command.industryType)) {
      return _reject(
        state,
        'Slot ${command.slotId} does not allow ${command.industryType.name}.',
      );
    }

    final updatedSlot = slot.copyWith(
      occupyingPlayerId: command.playerId,
      industryType: command.industryType,
    );
    final updatedCity = city.copyWith(
      slots: [
        for (final candidate in city.slots)
          if (candidate.id == updatedSlot.id) updatedSlot else candidate,
      ],
    );
    final updatedBoard = state.board.replaceCity(updatedCity);
    final event = IndustryBuiltEvent(
      sequence: state.nextEventSequence,
      playerId: command.playerId,
      cityId: command.cityId,
      slotId: command.slotId,
      industryType: command.industryType,
    );
    final updatedState = state.copyWith(
      board: updatedBoard,
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );

    return CommandResult(
      status: CommandResultStatus.applied,
      state: updatedState,
      events: [event],
    );
  }

  CommandResult _reject(GameState state, String reason) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: reason,
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: state.copyWith(
        events: [...state.events, event],
        nextEventSequence: state.nextEventSequence + 1,
      ),
      events: [event],
      rejectionReason: reason,
    );
  }
}
