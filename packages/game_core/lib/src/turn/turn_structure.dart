import '../state/game_state.dart';

/// Decides whose turn is next and whether the current turn is finished.
/// The engine calls this after every applied command; specific games
/// implement whatever turn order and action-count rules they need.
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
}
