import 'package:flutter_test/flutter_test.dart';
import 'package:tableforge/app/tableforge_app.dart';

void main() {
  testWidgets('renders the Tableforge app shell', (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    expect(find.text('Tableforge'), findsOneWidget);
    expect(find.text('Canal Era'), findsOneWidget);
  });
}
