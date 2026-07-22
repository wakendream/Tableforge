import 'package:game_core/game_core.dart';

import '../commands/scout_command.dart';
import '../events/scouted_event.dart';

class ScoutRule implements Rule<ScoutCommand> {
  @override
  String get commandType => 'birmingham.scout';

  @override
  RuleResult validate(GameState state, ScoutCommand command) {
    final player = state.playerById(command.playerId);
    if (player == null) {
      return RuleResult.illegal(
        'Player ${command.playerId} does not exist.',
      );
    }

    if (command.discardCardIds.length != 2) {
      return RuleResult.illegal(
        'Scout requires discarding exactly 2 cards.',
      );
    }

    final seenCardIds = <String>{};
    for (final cardId in command.discardCardIds) {
      if (!seenCardIds.add(cardId)) {
        return RuleResult.illegal('Card $cardId is listed more than once.');
      }
    }

    final hand = (player.attributes['hand'] as List? ?? const [])
        .cast<Map<String, Object?>>();
    final handIds = hand.map((card) => card['id'] as String?).toSet();

    for (final cardId in command.discardCardIds) {
      if (!handIds.contains(cardId)) {
        return RuleResult.illegal('Card $cardId is not in hand.');
      }
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, ScoutCommand command) {
    return [
      ScoutedEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        discardCardIds: List.unmodifiable(command.discardCardIds),
      ),
    ];
  }
}
