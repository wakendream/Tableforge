import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('builds an allowed industry into an empty city slot', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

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

    final city = result.state.board.cityById('birmingham');
    final slot =
        city.slots.firstWhere((slot) => slot.id == 'birmingham-slot-1');
    expect(slot.occupyingPlayerId, 'human');
    expect(slot.industryType, IndustryType.manufacturer);

    expect(result.events, hasLength(1));
    expect(result.events.single, isA<IndustryBuiltEvent>());
  });

  test('rejects building an industry that the slot does not allow', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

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
    expect(result.rejectionReason,
        'Slot birmingham-slot-1 does not allow brewery.');
    expect(
        result.state.board.cityById('birmingham').slots.first.occupyingPlayerId,
        isNull);
  });

  test('rejects building into an occupied slot', () {
    final engine = GameEngine();
    final initial = NewGame.create(seed: 42);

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
        playerId: 'mautoma',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.ironWorks,
      ),
    );

    expect(second.isApplied, isFalse);
    expect(
        second.rejectionReason, 'Slot birmingham-slot-1 is already occupied.');
  });
}
