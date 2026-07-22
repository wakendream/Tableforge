import 'package:game_core/game_core.dart';

import '../commands/discard_cards_command.dart';
import '../events/cards_discarded_event.dart';

class DiscardCardsRule implements Rule<DiscardCardsCommand> {
  @override
  String get commandType => 'birmingham.discardCards';

  @override
  RuleResult validate(GameState state, DiscardCardsCommand command) {
    final player = state.playerById(command.playerId);
    if (player == null) {
      return RuleResult.illegal(
        'Player ${command.playerId} does not exist.',
      );
    }

    final seenCardIds = <String>{};
    for (final cardId in command.cardIds) {
      if (!seenCardIds.add(cardId)) {
        return RuleResult.illegal('Card $cardId is listed more than once.');
      }
    }

    final hand = (player.attributes['hand'] as List? ?? const [])
        .cast<Map<String, Object?>>();
    final handIds = hand.map((card) => card['id'] as String?).toSet();

    for (final cardId in command.cardIds) {
      if (!handIds.contains(cardId)) {
        return RuleResult.illegal('Card $cardId is not in hand.');
      }
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, DiscardCardsCommand command) {
    return [
      CardsDiscardedEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cardIds: List.unmodifiable(command.cardIds),
      ),
    ];
  }
}
