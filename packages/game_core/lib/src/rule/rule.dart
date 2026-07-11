import '../command/game_command.dart';
import '../event/game_event.dart';
import '../state/game_state.dart';

/// The outcome of [Rule.validate]: either the command is legal, or it is
/// not and [reason] explains why (used to build [CommandRejectedEvent]).
class RuleResult {
  const RuleResult._(this.isLegal, this.reason);

  factory RuleResult.legal() => const RuleResult._(true, null);
  factory RuleResult.illegal(String reason) => RuleResult._(false, reason);

  final bool isLegal;
  final String? reason;
}

/// A single game rule: it knows how to validate one command type and,
/// once validated, resolve it into the events that should happen. Rules
/// never mutate [GameState] directly — only [EventReducer]s do that.
abstract class Rule<C extends GameCommand> {
  String get commandType;

  RuleResult validate(GameState state, C command);
  List<GameEvent> resolve(GameState state, C command);
}
