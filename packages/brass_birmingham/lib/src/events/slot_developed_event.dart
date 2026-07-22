import 'package:game_core/game_core.dart';

class SlotDevelopedEvent extends GameEvent {
  const SlotDevelopedEvent({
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
  String get type => 'birmingham.slotDeveloped';

  @override
  Map<String, Object?> get payload => {
        'playerId': playerId,
        'cityId': cityId,
        'slotId': slotId,
      };
}
