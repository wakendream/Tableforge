/// A fact that actually happened as a result of a legal command. Events
/// are the only way [GameState] changes. `type` and `payload` carry all
/// game-specific meaning; the engine only routes and sequences events.
abstract class GameEvent {
  const GameEvent();

  int get sequence;
  String get type;
  Map<String, Object?> get payload;
}
