import 'package:game_core/game_core.dart';

class TakeLoanCommand extends GameCommand {
  const TakeLoanCommand({required super.playerId});

  @override
  String get type => 'birmingham.takeLoan';

  @override
  Map<String, Object?> get payload => const {};
}
