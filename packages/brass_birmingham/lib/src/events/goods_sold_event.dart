import 'package:game_core/game_core.dart';

class GoodsSoldEvent extends GameEvent {
  const GoodsSoldEvent({
    required this.sequence,
    required this.playerId,
    required this.cityId,
    required this.slotId,
  });

  @override
  final int sequence;

  final String playerId;
  final String cityId;
  final String slotId;

  @override
  String get type => 'birmingham.goodsSold';

  @override
  Map<String, Object?> get payload => {
        'playerId': playerId,
        'cityId': cityId,
        'slotId': slotId,
      };
}
