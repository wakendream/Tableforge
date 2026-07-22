import 'package:flutter/material.dart';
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

  testWidgets('tapping Build dispatches a command that updates the shown state',
      (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    expect(find.text('Actions: 0'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Build'));
    await tester.pump();

    expect(find.text('Actions: 0'), findsNothing);
    expect(find.text('Actions: 1'), findsOneWidget);
  });

  testWidgets('rejected commands show a SnackBar instead of silently failing',
      (tester) async {
    await tester.pumpWidget(const TableforgeApp());

    // Build twice to occupy the two manufacturer slots, then tap Build again
    // so the UI shows the explicit "no open slot" snackbar instead of doing
    // nothing.
    await tester.tap(find.widgetWithText(FilledButton, 'Build'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Loan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Build'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Loan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Build'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('No open manufacturer slot.'), findsOneWidget);
  });
}
