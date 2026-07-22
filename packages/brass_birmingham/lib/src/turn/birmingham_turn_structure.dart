import 'package:game_core/game_core.dart';

import '../utils/action_counter.dart';

/// Birmingham uses two actions per player turn. Action reducers increment
/// `actionsTakenThisTurn`; the generic engine asks this structure whether the
/// turn is complete after every successfully applied command.
class BirminghamTurnStructure implements TurnStructure {
  static const actionsPerTurn = 2;

  @override
  String nextPlayerId(GameState state) {
    final currentIndex = state.players.indexWhere(
      (player) => player.id == state.currentPlayerId,
    );
    final nextIndex = (currentIndex + 1) % state.players.length;
    return state.players[nextIndex].id;
  }

  @override
  bool isTurnComplete(GameState state) {
    return actionsTakenThisTurn(state) >= actionsPerTurn;
  }

  @override
  GameState advanceTurn(GameState state) {
    return state.copyWith(
      turnNumber: state.turnNumber + 1,
      currentPlayerId: nextPlayerId(state),
      attributes: resetActionCount(state),
    );
  }
}
