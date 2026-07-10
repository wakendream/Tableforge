import 'package:flutter_test/flutter_test.dart';
import 'package:tableforge/app/tableforge_app.dart';

void main() {
  testWidgets('renders the map-first game shell', (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    expect(find.text('Tableforge'), findsOneWidget);
    expect(find.text('Canal Era'), findsOneWidget);
    expect(find.text('Human Player'), findsOneWidget);
    expect(find.text('Birmingham'), findsOneWidget);
    expect(find.text('Wolverhampton'), findsOneWidget);
    expect(find.text('Coventry'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);
  });
}
