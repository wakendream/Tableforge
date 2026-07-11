import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('stores id, name, kind, and attributes', () {
    const player = PlayerState(
      id: 'human',
      name: 'Human Player',
      kind: 'human',
      attributes: {'money': 17},
    );

    expect(player.id, 'human');
    expect(player.name, 'Human Player');
    expect(player.kind, 'human');
    expect(player.attributes['money'], 17);
  });

  test('copyWith replaces attributes without touching id/name/kind', () {
    const player = PlayerState(
      id: 'human',
      name: 'Human Player',
      kind: 'human',
      attributes: {'money': 17},
    );

    final updated = player.copyWith(attributes: {'money': 20});

    expect(updated.id, 'human');
    expect(updated.name, 'Human Player');
    expect(updated.kind, 'human');
    expect(updated.attributes['money'], 20);
  });
}
