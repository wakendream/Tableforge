import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  test('CommandRejectedEvent carries sequence, type, and reason payload', () {
    const event =
        CommandRejectedEvent(sequence: 3, reason: 'Unknown command type: foo');

    expect(event.sequence, 3);
    expect(event.type, 'command.rejected');
    expect(event.payload['reason'], 'Unknown command type: foo');
    expect(event.reason, 'Unknown command type: foo');
  });
}
