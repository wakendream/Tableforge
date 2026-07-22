import 'package:game_core/game_core.dart';

class DiscardCardsCommand extends GameCommand {
  const DiscardCardsCommand({required super.playerId, required this.cardIds});

  final List<String> cardIds;

  @override
  String get type => 'birmingham.discardCards';

  @override
  Map<String, Object?> get payload => {'cardIds': cardIds};
}
