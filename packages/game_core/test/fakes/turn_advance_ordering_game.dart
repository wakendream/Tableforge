// A minimal fake game used only to prove that GameEngine checks end
// conditions before advancing the turn. The game has one player, one zone
// ("flags") holding a single entity ("switch") whose `flag` attribute
// starts at false. The only command flips it to true. The turn structure
// always completes and resets `flag` back to false on advance (mirroring
// how Birmingham resets `actionsTakenThisTurn` on turn advance). The game
// ends when `flag` is true. If the engine advanced the turn before
// checking end conditions, the reset would hide the flip and the game
// would never end.
import 'package:game_core/game_core.dart';

class FlipFlagCommand extends GameCommand {
  const FlipFlagCommand({required super.playerId});

  @override
  String get type => 'flag.flip';

  @override
  Map<String, Object?> get payload => const {};
}

class FlagFlippedEvent extends GameEvent {
  const FlagFlippedEvent({required this.sequence});

  @override
  final int sequence;

  @override
  String get type => 'flag.flipped';

  @override
  Map<String, Object?> get payload => const {};
}

class FlipFlagRule implements Rule<FlipFlagCommand> {
  @override
  String get commandType => 'flag.flip';

  @override
  RuleResult validate(GameState state, FlipFlagCommand command) {
    return RuleResult.legal();
  }

  @override
  List<GameEvent> resolve(GameState state, FlipFlagCommand command) {
    return [FlagFlippedEvent(sequence: state.nextEventSequence)];
  }
}

class FlipFlagReducer implements EventReducer {
  @override
  bool canApply(GameEvent event) => event is FlagFlippedEvent;

  @override
  GameState apply(GameState state, GameEvent event) {
    final flagsZone = state.zoneById('flags')!;
    final updatedZone = flagsZone.replaceEntity(
      const ZoneEntity(id: 'switch', attributes: {'flag': true}),
    );
    return state.copyWith(
      zones: {...state.zones, 'flags': updatedZone},
    );
  }
}

/// A turn structure whose [advanceTurn] resets `flag` back to false, just
/// as Birmingham resets `actionsTakenThisTurn` at a turn boundary. Always
/// reports the turn as complete so every successful command advances it.
class FlagResettingTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;

  @override
  GameState advanceTurn(GameState state) {
    final flagsZone = state.zoneById('flags')!;
    final resetZone = flagsZone.replaceEntity(
      const ZoneEntity(id: 'switch', attributes: {'flag': false}),
    );
    return state.copyWith(
      turnNumber: state.turnNumber + 1,
      zones: {...state.zones, 'flags': resetZone},
    );
  }
}

class FlagIsTrueCondition implements EndCondition {
  @override
  bool isGameEnded(GameState state) {
    final switchEntity = state.zoneById('flags')!.entityById('switch')!;
    return switchEntity.attributes['flag']! as bool;
  }
}

GameState createTurnAdvanceOrderingGameState() {
  return const GameState(
    seed: 1,
    turnNumber: 1,
    currentPlayerId: 'player-1',
    players: [
      PlayerState(
          id: 'player-1', name: 'Player One', kind: 'human', attributes: {}),
    ],
    zones: {
      'flags': Zone(
        id: 'flags',
        entities: [
          ZoneEntity(id: 'switch', attributes: {'flag': false})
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
