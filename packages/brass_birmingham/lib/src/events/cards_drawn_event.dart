import 'package:game_core/game_core.dart';

class CardsDrawnEvent extends GameEvent {
  const CardsDrawnEvent({
    required this.sequence,
    required this.playerId,
    required this.cardIds,
  });

  @override
  final int sequence;

  final String playerId;
  final List<String> cardIds;

  @override
  String get type => 'birmingham.cardsDrawn';

  @override
  Map<String, Object?> get payload =>
      {'playerId': playerId, 'cardIds': cardIds};
}
