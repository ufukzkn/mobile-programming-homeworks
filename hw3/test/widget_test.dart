import 'package:campus_messenger/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('room code creation and normalized join inputs', (tester) async {
    final joins = <(String, String)>[];
    await tester.pumpWidget(
      MessengerApp(
        home: JoinScreen(
          joinRoom: (name, code) async {
            joins.add((name, code));
            throw Exception('Test connection error');
          },
        ),
      ),
    );
    final button = find.text('Join room');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a display name of up to 24 characters.'),
      findsOneWidget,
    );
    expect(find.text('Use a 12-character room code.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '  Ada  ');
    await tester.tap(find.byTooltip('Generate room code'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(joins.single.$1, 'Ada');
    expect(joins.single.$2, matches(r'^[A-Z0-9]{12}$'));
    expect(
      find.text('Could not join. Check your connection and try again.'),
      findsOneWidget,
    );
  });
}
