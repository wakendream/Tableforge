import '../event/game_event.dart';
import '../rule/event_reducer.dart';
import '../state/game_state.dart';

/// Rebuilds a [GameState] by applying a recorded event list on top of an
/// initial state. This is what makes state fully derivable from
/// `initialState + events` — the basis for save/load, debugging, and
/// future network state sync.
class Replayer {
  Replayer({required List<EventReducer> reducers}) : _reducers = reducers;

  final List<EventReducer> _reducers;

  GameState replay(GameState initialState, List<GameEvent> events) {
    var state = initialState.copyWith(events: const [], nextEventSequence: 1);
    for (final event in events) {
      state = _applyEvent(state, event);
    }
    return state;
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
}
