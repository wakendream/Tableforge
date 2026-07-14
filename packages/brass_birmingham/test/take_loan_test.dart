import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('taking a loan adds money, lowers income, and counts as an action', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result =
        game.engine.apply(game.state, const TakeLoanCommand(playerId: 'human'));

    final human = result.state.playerById('human')!;
    expect(result.isApplied, isTrue);
    expect(human.attributes['money'], 47);
    expect(human.attributes['income'], 7);
    expect(result.state.attributes['actionsTakenThisTurn'], 1);
    expect(result.events.single, isA<LoanTakenEvent>());
  });

  test('income does not drop below zero', () {
    final game = BirminghamGame.newGame(seed: 42);
    var state = game.state;
    for (var i = 0; i < 4; i++) {
      state = game.engine
          .apply(state, TakeLoanCommand(playerId: state.currentPlayerId))
          .state;
    }

    final human = state.playerById('human')!;
    expect(human.attributes['income'], 4);
  });

  test('rejects loan for missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine
        .apply(game.state, const TakeLoanCommand(playerId: 'missing'));

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });
}
