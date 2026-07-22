import 'package:game_core/game_core.dart';

class DrawCardsCommand extends GameCommand {
  const DrawCardsCommand({required super.playerId, required this.count});

  final int count;

  @override
  String get type => 'birmingham.drawCards';

  @override
  Map<String, Object?> get payload => {'count': count};
}
