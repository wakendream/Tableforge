import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('first legal Mautoma policy picks the first legal city/slot/industry',
      () {
    final game = BirminghamGame.newGame(seed: 42);
    final state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    final command = policy.chooseCommand(state);
    expect(command, isA<BuildIndustryCommand>());
    final buildCommand = command!;
    expect(buildCommand.playerId, equals('automa'));
    expect(buildCommand.cityId, equals('birmingham'));
    expect(buildCommand.slotId, equals('birmingham-slot-1'));
    expect(buildCommand.industryType, equals(IndustryType.manufacturer));

    final result = game.engine.apply(state, command);
    expect(result.isApplied, isTrue);
    expect(result.events, isNotEmpty);
  });

  test('first legal Mautoma policy returns null when every slot is occupied',
      () {
    final game = BirminghamGame.newGame(seed: 42);
    var state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    final mapZone = state.zoneById('map')!;
    final totalSlots =
        mapZone.entities.expand((city) => BoardQueries.citySlots(city)).length;

    for (var i = 0; i < totalSlots; i++) {
      final command = policy.chooseCommand(state);
      expect(command, isNotNull);
      final result = game.engine.apply(state, command!);
      expect(result.isApplied, isTrue);
      state = result.state.copyWith(currentPlayerId: 'automa');
    }

    expect(policy.chooseCommand(state), isNull);
  });
}
