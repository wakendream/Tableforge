// A minimal fake game used only to test game_core's genericity. The game
// has one player, one zone ("counter") holding a single entity ("value")
// whose `count` attribute starts at 0. The only command increments it.
// The game ends when count reaches 3.
import 'package:game_core/game_core.dart';

class IncrementCommand extends GameCommand {
  const IncrementCommand({required super.playerId});

  @override
  String get type => 'counting.increment';

  @override
  Map<String, Object?> get payload => const {};
}

class UnknownCountingCommand extends GameCommand {
  const UnknownCountingCommand({required super.playerId});

  @override
  String get type => 'counting.unknown';

  @override
  Map<String, Object?> get payload => const {};
}

class IncrementedEvent extends GameEvent {
  const IncrementedEvent({required this.sequence, required this.newCount});

  @override
  final int sequence;

  final int newCount;

  @override
  String get type => 'counting.incremented';

  @override
  Map<String, Object?> get payload => {'newCount': newCount};
}

class IncrementRule implements Rule<IncrementCommand> {
  @override
  String get commandType => 'counting.increment';

  @override
  RuleResult validate(GameState state, IncrementCommand command) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    final count = counter.attributes['count']! as int;
    if (count >= 3) {
      return RuleResult.illegal('Counter already reached the limit.');
    }
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, IncrementCommand command) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    final count = counter.attributes['count']! as int;
    return [
      IncrementedEvent(sequence: state.nextEventSequence, newCount: count + 1),
    ];
  }
}

class IncrementReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is IncrementedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final incremented = event as IncrementedEvent;
    final counterZone = state.zoneById('counter')!;
    final updatedZone = counterZone.replaceEntity(
      ZoneEntity(id: 'value', attributes: {'count': incremented.newCount}),
    );
    return state.copyWith(
      zones: {...state.zones, 'counter': updatedZone},
    );
  }
}

class SinglePlayerTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;

  @override
  GameState advanceTurn(GameState state) {
    return state.copyWith(turnNumber: state.turnNumber + 1);
  }
}

class CounterReachedLimitCondition implements EndCondition {
  @override
  bool isGameEnded(GameState state) {
    final counter = state.zoneById('counter')!.entityById('value')!;
    return (counter.attributes['count']! as int) >= 3;
  }
}

GameState createCountingGameState() {
  return const GameState(
    seed: 1,
    turnNumber: 1,
    currentPlayerId: 'player-1',
    players: [
      PlayerState(
          id: 'player-1', name: 'Player One', kind: 'human', attributes: {}),
    ],
    zones: {
      'counter': Zone(
        id: 'counter',
        entities: [
          ZoneEntity(id: 'value', attributes: {'count': 0})
        ],
        attributes: {},
      ),
    },
    attributes: {},
    events: [],
    nextEventSequence: 1,
    isEnded: false,
  );
}
