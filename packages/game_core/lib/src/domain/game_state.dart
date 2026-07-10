import 'enums.dart';
import 'events.dart';
import 'map.dart';
import 'player.dart';

class GameState {
  const GameState({
    required this.seed,
    required this.era,
    required this.currentPlayerId,
    required this.players,
    required this.board,
    required this.events,
    required this.nextEventSequence,
  });

  final int seed;
  final Era era;
  final String currentPlayerId;
  final List<PlayerState> players;
  final BoardState board;
  final List<GameEvent> events;
  final int nextEventSequence;

  PlayerState playerById(String playerId) {
    return players.firstWhere((player) => player.id == playerId);
  }

  GameState copyWith({
    Era? era,
    String? currentPlayerId,
    List<PlayerState>? players,
    BoardState? board,
    List<GameEvent>? events,
    int? nextEventSequence,
  }) {
    return GameState(
      seed: seed,
      era: era ?? this.era,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      players: players ?? this.players,
      board: board ?? this.board,
      events: events ?? this.events,
      nextEventSequence: nextEventSequence ?? this.nextEventSequence,
    );
  }
}
