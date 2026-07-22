import '../command/command_result.dart';
import '../command/game_command.dart';
import '../event/game_event.dart';
import '../rule/event_reducer.dart';
import '../rule/rule.dart';
import '../state/game_state.dart';
import '../turn/end_condition.dart';
import '../turn/turn_structure.dart';

/// The generic engine loop shared by every game built on `game_core`.
/// It knows nothing about any specific game's rules — it only routes
/// commands to the [Rule] registered for their `type`, applies the
/// resulting events through [EventReducer]s, and checks turn/end state.
class GameEngine {
  GameEngine({
    required List<Rule> rules,
    required List<EventReducer> reducers,
    required this.turnStructure,
    required List<EndCondition> endConditions,
  })  : _rulesByType = {for (final rule in rules) rule.commandType: rule},
        _reducers = reducers,
        _endConditions = endConditions;

  final Map<String, Rule> _rulesByType;
  final List<EventReducer> _reducers;
  final List<EndCondition> _endConditions;
  final TurnStructure turnStructure;

  CommandResult apply(GameState state, GameCommand command) {
    final rule = _rulesByType[command.type];
    if (rule == null) {
      return _reject(state, 'Unknown command type: ${command.type}');
    }

    if (state.playerById(command.playerId) == null) {
      return _reject(state, 'Player ${command.playerId} does not exist.');
    }

    if (command.playerId != state.currentPlayerId) {
      return _reject(
        state,
        'It is ${state.currentPlayerId}\'s turn, not ${command.playerId}\'s.',
      );
    }

    final legality = rule.validate(state, command);
    if (!legality.isLegal) {
      return _reject(state, legality.reason!);
    }

    final events = rule.resolve(state, command);
    var nextState = state;
    for (final event in events) {
      nextState = _applyEvent(nextState, event);
    }

    nextState = _checkEndConditions(nextState);

    if (!nextState.isEnded && turnStructure.isTurnComplete(nextState)) {
      nextState = turnStructure.advanceTurn(nextState);
    }

    return CommandResult(
      status: CommandResultStatus.applied,
      state: nextState,
      events: events,
    );
  }

  GameState _applyEvent(GameState state, GameEvent event) {
    EventReducer? matchingReducer;
    for (final reducer in _reducers) {
      if (reducer.canApply(event)) {
        matchingReducer = reducer;
        break;
      }
    }
    if (matchingReducer == null) {
      throw StateError('No reducer registered for event type "${event.type}".');
    }

    final stateWithEvent = state.copyWith(
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );
    return matchingReducer.apply(stateWithEvent, event);
  }

  GameState _checkEndConditions(GameState state) {
    for (final condition in _endConditions) {
      if (condition.isGameEnded(state)) {
        return state.copyWith(isEnded: true);
      }
    }
    return state;
  }

  CommandResult _reject(GameState state, String reason) {
    final event = CommandRejectedEvent(
      sequence: state.nextEventSequence,
      reason: reason,
    );
    final nextState = state.copyWith(
      events: [...state.events, event],
      nextEventSequence: state.nextEventSequence + 1,
    );

    return CommandResult(
      status: CommandResultStatus.rejected,
      state: nextState,
      events: [event],
      rejectionReason: reason,
    );
  }
}
