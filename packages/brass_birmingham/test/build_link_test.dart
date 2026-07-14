import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('builds an unbuilt link', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const BuildLinkCommand(
        playerId: 'human',
        linkId: 'birmingham-wolverhampton',
      ),
    );

    expect(result.isApplied, isTrue);
    expect(
      BoardQueries.linkOwner(
        result.state.zoneById('map')!,
        'birmingham-wolverhampton',
      ),
      'human',
    );
    expect(result.state.attributes['actionsTakenThisTurn'], 1);
    expect(result.events.single, isA<LinkBuiltEvent>());
  });

  test('rejects building an unknown link', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const BuildLinkCommand(playerId: 'human', linkId: 'missing'),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Link missing does not exist.');
  });

  test('rejects building an already-built link', () {
    final game = BirminghamGame.newGame(seed: 42);
    final first = game.engine.apply(
      game.state,
      const BuildLinkCommand(
        playerId: 'human',
        linkId: 'birmingham-wolverhampton',
      ),
    );
    final second = game.engine.apply(
      first.state,
      const BuildLinkCommand(
        playerId: 'automa',
        linkId: 'birmingham-wolverhampton',
      ),
    );

    expect(second.isRejected, isTrue);
    expect(
      second.rejectionReason,
      'Link birmingham-wolverhampton is already built.',
    );
  });

  test('rejects building a link for a missing player', () {
    final game = BirminghamGame.newGame(seed: 42);
    final result = game.engine.apply(
      game.state,
      const BuildLinkCommand(
        playerId: 'missing',
        linkId: 'birmingham-wolverhampton',
      ),
    );

    expect(result.isRejected, isTrue);
    expect(result.rejectionReason, 'Player missing does not exist.');
  });
}
