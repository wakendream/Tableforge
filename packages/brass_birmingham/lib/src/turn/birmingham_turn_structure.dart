import 'package:game_core/game_core.dart';

/// Alternates between the two seeded players ('human' and 'automa')
/// after every applied command. Birmingham's real two-action-per-turn
/// structure will refine this later; for the v1 skeleton one command
/// completes the turn.
class BirminghamTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) {
    return state.currentPlayerId == 'human' ? 'automa' : 'human';
  }

  @override
  bool isTurnComplete(GameState state) => true;

  @override
  GameState advanceTurn(GameState state) => state;
}
