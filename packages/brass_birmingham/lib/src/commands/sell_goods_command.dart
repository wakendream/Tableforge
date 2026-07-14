import 'package:game_core/game_core.dart';

class SellGoodsCommand extends GameCommand {
  const SellGoodsCommand({
    required super.playerId,
    required this.cityId,
    required this.slotId,
  });

  final String cityId;
  final String slotId;

  @override
  String get type => 'birmingham.sellGoods';

  @override
  Map<String, Object?> get payload => {'cityId': cityId, 'slotId': slotId};
}
