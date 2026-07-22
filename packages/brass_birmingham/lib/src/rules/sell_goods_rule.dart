import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../commands/sell_goods_command.dart';
import '../events/goods_sold_event.dart';
import '../industry_type.dart';
import '../queries/board_queries.dart';

const _sellableIndustries = {
  IndustryType.manufacturer,
  IndustryType.cottonMill,
  IndustryType.pottery,
};

class SellGoodsRule implements Rule<SellGoodsCommand> {
  @override
  String get commandType => 'birmingham.sellGoods';

  @override
  RuleResult validate(GameState state, SellGoodsCommand command) {
    if (state.playerById(command.playerId) == null) {
      return RuleResult.illegal('Player ${command.playerId} does not exist.');
    }

    final city = state.zoneById('map')!.entityById(command.cityId);
    if (city == null) {
      return RuleResult.illegal('City ${command.cityId} does not exist.');
    }

    final slot = BoardQueries.citySlots(city)
        .where((slot) => slot.id == command.slotId)
        .firstOrNull;
    if (slot == null) {
      return RuleResult.illegal(
        'Slot ${command.slotId} does not exist in city ${command.cityId}.',
      );
    }

    if (slot.occupyingPlayerId != command.playerId) {
      return RuleResult.illegal(
        'Slot ${command.slotId} is not occupied by player ${command.playerId}.',
      );
    }

    if (slot.sold) {
      return RuleResult.illegal(
        'Slot ${command.slotId} has already been sold.',
      );
    }

    if (!_sellableIndustries.contains(slot.industryType)) {
      return RuleResult.illegal(
        'Slot ${command.slotId} has no sellable goods.',
      );
    }

    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, SellGoodsCommand command) {
    return [
      GoodsSoldEvent(
        sequence: state.nextEventSequence,
        playerId: command.playerId,
        cityId: command.cityId,
        slotId: command.slotId,
      ),
    ];
  }
}
