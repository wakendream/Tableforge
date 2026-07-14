import 'package:game_core/game_core.dart';

class BuildLinkCommand extends GameCommand {
  const BuildLinkCommand({required super.playerId, required this.linkId});

  final String linkId;

  @override
  String get type => 'birmingham.buildLink';

  @override
  Map<String, Object?> get payload => {'linkId': linkId};
}
