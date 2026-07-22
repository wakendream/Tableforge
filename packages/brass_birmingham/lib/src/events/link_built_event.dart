import 'package:game_core/game_core.dart';

class LinkBuiltEvent extends GameEvent {
  const LinkBuiltEvent({
    required this.sequence,
    required this.playerId,
    required this.linkId,
  });

  @override
  final int sequence;

  final String playerId;
  final String linkId;

  @override
  String get type => 'birmingham.linkBuilt';

  @override
  Map<String, Object?> get payload => {'playerId': playerId, 'linkId': linkId};
}
