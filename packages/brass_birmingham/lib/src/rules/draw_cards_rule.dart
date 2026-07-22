import 'package:game_core/game_core.dart';

import '../commands/draw_cards_command.dart';
import '../events/cards_drawn_event.dart';

class DrawCardsRule implements Rule<DrawCardsCommand> {
  @override
  String get commandType => 'birmingham.drawCards';

  @override
  RuleResult validate(GameState state, DrawCardsCommand command) {
    if (state.playerById(command.playerId) == null) {
      return RuleResult.illegal(
        'Player ${command.playerId} does not exist.',
      );
    }
    if (command.count < 0) {
      return RuleResult.illegal('Cannot draw a negative number of cards.');
    }

    final deckSize = state.zoneById('drawDeck')!.entities.length;
    if (deckSize < command.count) {
      return RuleResult.illegal(
        'Draw deck only has $deckSize cards, cannot draw ${command.count}.',
      );
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, DrawCardsCommand command) {
    final deck = state.zoneById('drawDeck')!;
    final drawn = deck.entities.reversed
        .take(command.count)
        .map((card) => card.id)
        .toList();
    return [
      CardsDrawnEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cardIds: drawn,
      ),
    ];
  }
}
