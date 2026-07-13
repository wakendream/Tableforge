import 'player_state.dart';
import 'zone.dart';
import '../event/game_event.dart';

/// The full state of a game in progress. Contains only generic
/// bookkeeping (players, zones, turn/event counters) plus a free-form
/// [attributes] bag for anything a specific game needs globally (era,
/// deck state, action counters, ...). The engine never interprets
/// [attributes] or the contents of [zones].
class GameState {
  const GameState({
    required this.seed,
    required this.turnNumber,
    required this.currentPlayerId,
    required this.players,
    required this.zones,
    required this.attributes,
    required this.events,
    required this.nextEventSequence,
    required this.isEnded,
  });

  final int seed;
  final int turnNumber;
  final String currentPlayerId;
  final List<PlayerState> players;
  final Map<String, Zone> zones;
  final Map<String, Object?> attributes;
  final List<GameEvent> events;
  final int nextEventSequence;
  final bool isEnded;

  PlayerState? playerById(String playerId) {
    for (final player in players) {
      if (player.id == playerId) {
        return player;
      }
    }
    return null;
  }

  Zone? zoneById(String zoneId) => zones[zoneId];

  GameState copyWith({
    int? turnNumber,
    String? currentPlayerId,
    List<PlayerState>? players,
    Map<String, Zone>? zones,
    Map<String, Object?>? attributes,
    List<GameEvent>? events,
    int? nextEventSequence,
    bool? isEnded,
  }) {
    return GameState(
      seed: seed,
      turnNumber: turnNumber ?? this.turnNumber,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      players: players ?? this.players,
      zones: zones ?? this.zones,
      attributes: attributes ?? this.attributes,
      events: events ?? this.events,
      nextEventSequence: nextEventSequence ?? this.nextEventSequence,
      isEnded: isEnded ?? this.isEnded,
    );
  }
}
