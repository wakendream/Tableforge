/// A fact that actually happened as a result of a legal command. Events
/// are the only way [GameState] changes. `type` and `payload` carry all
/// game-specific meaning; the engine only routes and sequences events.
abstract class GameEvent {
  const GameEvent();

  int get sequence;
  String get type;
  Map<String, Object?> get payload;
}

/// Produced by [GameEngine.apply] whenever a command is illegal or
/// unroutable. Always present in `game_core` regardless of which specific
/// game is running, so every game gets a consistent rejection event.
class CommandRejectedEvent extends GameEvent {
  const CommandRejectedEvent({required this.sequence, required this.reason});

  @override
  final int sequence;

  final String reason;

  @override
  String get type => 'command.rejected';

  @override
  Map<String, Object?> get payload => {'reason': reason};
}
