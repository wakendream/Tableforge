import 'package:game_core/game_core.dart';

class ScoutedEvent extends GameEvent {
  const ScoutedEvent({
    required this.sequence,
    required this.playerId,
    required this.discardCardIds,
  });

  @override
  final int sequence;

  final String playerId;
  final List<String> discardCardIds;

  @override
  String get type => 'birmingham.scouted';

  @override
  Map<String, Object?> get payload => {
        'playerId': playerId,
        'discardCardIds': discardCardIds,
      };
}
