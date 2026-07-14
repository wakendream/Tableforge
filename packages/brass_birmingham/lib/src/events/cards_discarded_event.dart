import 'package:game_core/game_core.dart';

class CardsDiscardedEvent extends GameEvent {
  const CardsDiscardedEvent({
    required this.sequence,
    required this.playerId,
    required this.cardIds,
  });

  @override
  final int sequence;

  final String playerId;
  final List<String> cardIds;

  @override
  String get type => 'birmingham.cardsDiscarded';

  @override
  Map<String, Object?> get payload =>
      {'playerId': playerId, 'cardIds': cardIds};
}
