import 'package:game_core/game_core.dart';

import '../industry_type.dart';

class IndustryBuiltEvent extends GameEvent {
  const IndustryBuiltEvent({
    required this.sequence,
    required this.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  @override
  final int sequence;

  final String playerId;
  final String cityId;
  final String slotId;
  final IndustryType industryType;

  @override
  String get type => 'birmingham.industryBuilt';

  @override
  Map<String, Object?> get payload => {
        'playerId': playerId,
        'cityId': cityId,
        'slotId': slotId,
        'industryType': industryType,
      };
}
