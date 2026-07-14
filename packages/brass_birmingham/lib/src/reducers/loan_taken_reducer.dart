import 'package:game_core/game_core.dart';

import '../events/loan_taken_event.dart';
import '../utils/action_counter.dart';

class LoanTakenReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is LoanTakenEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final taken = event as LoanTakenEvent;
    final player = state.playerById(taken.playerId)!;

    final money = player.attributes['money'] as int? ?? 0;
    final income = player.attributes['income'] as int? ?? 0;
    final updatedPlayer = player.copyWith(
      attributes: {
        ...player.attributes,
        'money': money + 30,
        'income': (income - 3) < 0 ? 0 : (income - 3),
      },
    );

    final updatedPlayers = state.players
        .map((p) => p.id == taken.playerId ? updatedPlayer : p)
        .toList();

    return state.copyWith(
      players: updatedPlayers,
      attributes: incrementActionCount(state),
    );
  }
}
