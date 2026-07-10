import 'enums.dart';

sealed class GameEvent {
  const GameEvent({required this.sequence});

  final int sequence;
}

class GameCreatedEvent extends GameEvent {
  const GameCreatedEvent({required super.sequence, required this.seed});

  final int seed;
}

class IndustryBuiltEvent extends GameEvent {
  const IndustryBuiltEvent({
    required super.sequence,
    required this.playerId,
    required this.cityId,
    required this.slotId,
    required this.industryType,
  });

  final String playerId;
  final String cityId;
  final String slotId;
  final IndustryType industryType;
}

class CommandRejectedEvent extends GameEvent {
  const CommandRejectedEvent({
    required super.sequence,
    required this.reason,
  });

  final String reason;
}
