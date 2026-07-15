import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('first legal Mautoma policy returns a command that can be applied', () {
    final game = BirminghamGame.newGame(seed: 42);
    final state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    final command = policy.chooseCommand(state);
    expect(command, isNotNull);

    final result = game.engine.apply(state, command!);
    expect(result.isApplied, isTrue);
    expect(result.events, isNotEmpty);
  });

  test('first legal Mautoma policy returns null when every slot is occupied',
      () {
    final game = BirminghamGame.newGame(seed: 42);
    var state = game.state.copyWith(currentPlayerId: 'automa');
    const policy = FirstLegalMautomaPolicy();

    while (true) {
      final command = policy.chooseCommand(state);
      if (command == null) {
        break;
      }
      state = game.engine
          .apply(state, command)
          .state
          .copyWith(currentPlayerId: 'automa');
    }

    expect(policy.chooseCommand(state), isNull);
  });
}
