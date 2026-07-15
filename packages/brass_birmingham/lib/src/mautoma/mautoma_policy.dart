import 'package:game_core/game_core.dart';

abstract class MautomaPolicy {
  const MautomaPolicy();

  GameCommand? chooseCommand(GameState state);
}
