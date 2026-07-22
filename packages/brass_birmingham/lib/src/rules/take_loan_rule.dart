import 'package:game_core/game_core.dart';

import '../commands/take_loan_command.dart';
import '../events/loan_taken_event.dart';

class TakeLoanRule implements Rule<TakeLoanCommand> {
  @override
  String get commandType => 'birmingham.takeLoan';

  @override
  RuleResult validate(GameState state, TakeLoanCommand command) {
    if (state.playerById(command.playerId) == null) {
      return RuleResult.illegal('Player ${command.playerId} does not exist.');
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, TakeLoanCommand command) {
    return [
      LoanTakenEvent(
          sequence: state.nextEventSequence, playerId: command.playerId),
    ];
  }
}
