import 'package:game_core/game_core.dart';

/// State attribute key tracking how many actions the current player has
/// taken this turn.
const actionsTakenThisTurnKey = 'actionsTakenThisTurn';

/// Reads how many actions the current player has taken this turn.
int actionsTakenThisTurn(GameState state) {
  return state.attributes[actionsTakenThisTurnKey] as int? ?? 0;
}

/// Returns a copy of [state]'s attributes with the action count incremented.
Map<String, Object?> incrementActionCount(GameState state) {
  return {
    ...state.attributes,
    actionsTakenThisTurnKey: actionsTakenThisTurn(state) + 1,
  };
}

/// Returns a copy of [state]'s attributes with the action count reset to 0.
Map<String, Object?> resetActionCount(GameState state) {
  return {
    ...state.attributes,
    actionsTakenThisTurnKey: 0,
  };
}
