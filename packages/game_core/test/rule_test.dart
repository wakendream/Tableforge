import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('RuleResult.legal() is legal with no reason', () {
    final result = RuleResult.legal();

    expect(result.isLegal, isTrue);
    expect(result.reason, isNull);
  });

  test('RuleResult.illegal(reason) is not legal and carries the reason', () {
    final result = RuleResult.illegal('slot occupied');

    expect(result.isLegal, isFalse);
    expect(result.reason, 'slot occupied');
  });
}
