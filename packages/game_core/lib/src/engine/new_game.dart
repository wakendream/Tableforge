import '../data/seed_map.dart';
import '../domain/enums.dart';
import '../domain/game_state.dart';
import '../domain/player.dart';

class NewGame {
  const NewGame._();

  static GameState create({required int seed}) {
    return GameState(
      seed: seed,
      era: Era.canal,
      currentPlayerId: 'human',
      players: const [
        PlayerState(
          id: 'human',
          name: 'Human Player',
          kind: PlayerKind.human,
          money: 17,
          income: 10,
          score: 0,
        ),
        PlayerState(
          id: 'mautoma',
          name: 'Mautoma',
          kind: PlayerKind.mautoma,
          money: 0,
          income: 0,
          score: 0,
        ),
      ],
      board: SeedMap.board,
      events: const [],
      nextEventSequence: 1,
    );
  }
}
