import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('short command sequence advances through human and automa turns', () {
    final game = BirminghamGame.newGame(seed: 42);

    final humanLoan = game.engine.apply(
      game.state,
      const TakeLoanCommand(playerId: 'human'),
    );
    final humanBuild = game.engine.apply(
      humanLoan.state,
      const BuildIndustryCommand(
        playerId: 'human',
        cityId: 'birmingham',
        slotId: 'birmingham-cotton',
        industryType: IndustryType.cottonMill,
      ),
    );

    expect(humanBuild.state.currentPlayerId, 'automa');
    expect(humanBuild.state.attributes['actionsTakenThisTurn'], 0);

    final automaLoan = game.engine.apply(
      humanBuild.state,
      const TakeLoanCommand(playerId: 'automa'),
    );
    final automaLink = game.engine.apply(
      automaLoan.state,
      const BuildLinkCommand(
        playerId: 'automa',
        linkId: 'birmingham-wolverhampton',
      ),
    );

    expect(automaLink.state.currentPlayerId, 'human');
    expect(automaLink.state.turnNumber, 3);
  });
}
