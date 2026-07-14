import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  GameState buildInitialState() {
    return GameState(
      seed: 42,
      turnNumber: 1,
      currentPlayerId: 'human',
      players: const [
        PlayerState(
            id: 'human', name: 'Human Player', kind: 'human', attributes: {}),
        PlayerState(
            id: 'automa', name: 'Mautoma', kind: 'automa', attributes: {}),
      ],
      zones: {'map': BoardData.seedMapZone()},
      attributes: const {'actionsTakenThisTurn': 0},
      events: const [],
      nextEventSequence: 1,
      isEnded: false,
    );
  }

  GameEngine buildEngine() {
    return GameEngine(
      rules: [BuildIndustryRule()],
      reducers: [IndustryBuiltReducer()],
      turnStructure: _NoopTurnStructure(),
      endConditions: const [],
    );
  }

  test('builds an allowed industry into an empty city slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isTrue);
    expect(result.rejectionReason, isNull);

    final city = result.state.zoneById('map')!.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(city)
        .firstWhere((slot) => slot.id == 'birmingham-slot-1');
    expect(slot.occupyingPlayerId, 'human');
    expect(slot.industryType, IndustryType.manufacturer);

    expect(result.events, hasLength(1));
    expect(result.events.single, isA<IndustryBuiltEvent>());
  });

  test('rejects building an industry that the slot does not allow', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.brewery,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(
      result.rejectionReason,
      'Slot birmingham-slot-1 does not allow brewery.',
    );
  });

  test('rejects building into an occupied slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final first = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    final second = engine.apply(
      first.state,
      const BuildIndustryCommand(
        playerId: 'automa',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.ironWorks,
      ),
    );

    expect(second.isApplied, isFalse);
    expect(
        second.rejectionReason, 'Slot birmingham-slot-1 is already occupied.');
  });

  test('rejects building into an unknown city', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'nowhere',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason, 'City nowhere does not exist.');
  });

  test('rejects building into an unknown slot', () {
    final engine = buildEngine();
    final initial = buildInitialState();

    final result = engine.apply(
      initial,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'no-such-slot',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isFalse);
    expect(result.rejectionReason,
        'Slot no-such-slot does not exist in city birmingham.');
  });
}

class _NoopTurnStructure implements TurnStructure {
  @override
  String nextPlayerId(GameState state) => state.currentPlayerId;

  @override
  bool isTurnComplete(GameState state) => true;

  @override
  GameState advanceTurn(GameState state) => state;
}
