import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('creates a deterministic two-player canal era game', () {
    final game = BirminghamGame.newGame(seed: 42);

    expect(game.state.attributes['era'], 'canal');
    expect(game.state.players, hasLength(2));
    expect(game.state.currentPlayerId, 'human');
    expect(game.state.zones['map']!.entities, hasLength(3));
    expect(game.state.events, isEmpty);
  });

  test('newGame players start with expected money and income', () {
    final game = BirminghamGame.newGame(seed: 42);

    final human = game.state.playerById('human')!;
    expect(human.attributes['money'], 17);
    expect(human.attributes['income'], 10);
    expect(human.attributes['score'], 0);

    final automa = game.state.playerById('automa')!;
    expect(automa.attributes['money'], 0);
    expect(automa.attributes['income'], 0);
  });

  test('engine can apply a BuildIndustryCommand on the assembled game', () {
    final game = BirminghamGame.newGame(seed: 42);

    final result = game.engine.apply(
      game.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-slot-1',
        industryType: IndustryType.manufacturer,
      ),
    );

    expect(result.isApplied, isTrue);
  });
}
