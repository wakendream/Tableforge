// packages/game_core/lib/src/command/game_command.dart

/// Something a player (or the system) is attempting to do. A command may
/// be illegal — [Rule.validate] decides that. `type` selects which [Rule]
/// handles it; `payload` carries all game-specific parameters.
abstract class GameCommand {
  const GameCommand({required this.playerId});

  final String playerId;

  String get type;
  Map<String, Object?> get payload;
}
