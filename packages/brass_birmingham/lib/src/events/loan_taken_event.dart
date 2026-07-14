import 'package:game_core/game_core.dart';

class LoanTakenEvent extends GameEvent {
  const LoanTakenEvent({required this.sequence, required this.playerId});

  @override
  final int sequence;

  final String playerId;

  @override
  String get type => 'birmingham.loanTaken';

  @override
  Map<String, Object?> get payload => {'playerId': playerId};
}
