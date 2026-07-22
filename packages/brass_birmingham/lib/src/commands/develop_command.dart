import 'package:game_core/game_core.dart';

class DevelopCommand extends GameCommand {
  const DevelopCommand({
    required super.playerId,
    required this.cityId,
    required this.slotId,
  });

  final String cityId;
  final String slotId;

  @override
  String get type => 'birmingham.develop';

  @override
  Map<String, Object?> get payload => {'cityId': cityId, 'slotId': slotId};
}
