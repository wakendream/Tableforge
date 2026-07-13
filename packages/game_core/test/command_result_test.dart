// packages/game_core/test/command_result_test.dart
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

class _TestCommand extends GameCommand {
  const _TestCommand({required super.playerId});

  @override
  String get type => 'test.command';

  @override
  Map<String, Object?> get payload => const {};
}

GameState _fixtureState() {
  return const GameState(
    seed: 1,
    turnNumber: 1,
    currentPlayerId: 'human',
    players: [],
    zones: {},
    attributes: {},
    events: [],
    nextEventSequence: 1,
    isEnded: false,
  );
}

void main() {
  test('GameCommand exposes playerId, type, and payload', () {
    const command = _TestCommand(playerId: 'human');

    expect(command.playerId, 'human');
    expect(command.type, 'test.command');
    expect(command.payload, isEmpty);
  });

  test('CommandResult.isApplied is true only when status is applied', () {
    final state = _fixtureState();
    final applied = CommandResult(
      status: CommandResultStatus.applied,
      state: state,
      events: const [],
    );
    final rejected = CommandResult(
      status: CommandResultStatus.rejected,
      state: state,
      events: const [],
      rejectionReason: 'nope',
    );

    expect(applied.isApplied, isTrue);
    expect(rejected.isApplied, isFalse);
    expect(rejected.rejectionReason, 'nope');
  });
}
