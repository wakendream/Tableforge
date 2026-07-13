import '../event/game_event.dart';
import '../state/game_state.dart';

/// Applies one kind of event to [GameState]. Every event type produced by
/// any [Rule] must have exactly one reducer registered for it — a missing
/// reducer is a game-package configuration bug, not a runtime rejection,
/// and should surface immediately during development/testing.
abstract class EventReducer {
  bool canApply(GameEvent event);
  GameState apply(GameState state, GameEvent event);
}
