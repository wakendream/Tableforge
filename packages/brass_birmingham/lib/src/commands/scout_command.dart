import 'package:game_core/game_core.dart';

class ScoutCommand extends GameCommand {
  const ScoutCommand({
    required super.playerId,
    required this.discardCardIds,
  });

  final List<String> discardCardIds;

  @override
  String get type => 'birmingham.scout';

  @override
  Map<String, Object?> get payload => {'discardCardIds': discardCardIds};
}
