import '../state/game_state.dart';

/// Checked by the engine after every applied command. If any registered
/// [EndCondition] returns true, the engine marks [GameState.isEnded].
abstract class EndCondition {
  bool isGameEnded(GameState state);
}
