import 'package:game_core/game_core.dart';

import '../industry_type.dart';

class BuildIndustryCommand extends GameCommand {
  const BuildIndustryCommand({
    required super.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  final String cityId;
  final String slotId;
  final IndustryType industryType;

  @override
  String get type => 'birmingham.buildIndustry';

  @override
  Map<String, Object?> get payload => {
        'cityId': cityId,
        'slotId': slotId,
        'industryType': industryType,
      };
}
