import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tableforge/features/game/game_controller.dart';

void main() {
  test('dispatch applies a legal command and updates state', () {
    final controller = GameController.newGame(seed: 42);
    final initialMoney =
        controller.state.playerById('human')!.attributes['money'];

    final result = controller.dispatch(
      TakeLoanCommand(playerId: controller.state.currentPlayerId),
    );

    expect(result.isApplied, isTrue);
    expect(controller.state.playerById('human')!.attributes['money'],
        isNot(initialMoney));
    expect(controller.lastRejectionReason, isNull);
  });

  test('dispatch stores rejection reasons for illegal commands', () {
    final controller = GameController.newGame(seed: 42);

    final result = controller.dispatch(
      const TakeLoanCommand(playerId: 'missing-player'),
    );

    expect(result.isRejected, isTrue);
    expect(controller.lastRejectionReason,
        'Player missing-player does not exist.');
  });
}
