import 'package:game_core/game_core.dart';

import '../board_data.dart';
import '../reducers/industry_built_reducer.dart';
import '../rules/build_industry_rule.dart';
import '../turn/birmingham_turn_structure.dart';

/// A configured Birmingham game: a [GameEngine] wired with every
/// Birmingham rule/reducer, and the initial [GameState] to run it on.
/// This is the only entry point other packages (Flutter app, CLI, tests)
/// should use to start a Birmingham game.
class BirminghamGame {
  const BirminghamGame({required this.engine, required this.state});

  final GameEngine engine;
  final GameState state;

  static BirminghamGame newGame({required int seed}) {
    final engine = GameEngine(
      rules: [BuildIndustryRule()],
      reducers: [IndustryBuiltReducer()],
      turnStructure: BirminghamTurnStructure(),
      endConditions: const [],
    );

    final state = GameState(
      seed: seed,
      turnNumber: 1,
      currentPlayerId: 'human',
      players: const [
        PlayerState(
          id: 'human',
          name: 'Human Player',
          kind: 'human',
          attributes: {'money': 17, 'income': 10, 'score': 0, 'hand': []},
        ),
        PlayerState(
          id: 'automa',
          name: 'Mautoma',
          kind: 'automa',
          attributes: {'money': 0, 'income': 0, 'score': 0, 'hand': []},
        ),
      ],
      zones: {'map': BoardData.seedMapZone()},
      attributes: const {'era': 'canal', 'actionsTakenThisTurn': 0},
      events: const [],
      nextEventSequence: 1,
      isEnded: false,
    );

    return BirminghamGame(engine: engine, state: state);
  }
}
