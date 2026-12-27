import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:shelf_stock/main.dart';
import 'package:shelf_stock/product_repository.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('barcode search, validated CRUD and recovery from disk', (
    tester,
  ) async {
    final workspace = await Directory.systemTemp.createTemp(
      'shelf-stock-test-',
    );
    final databasePath = path.join(workspace.path, 'inventory.db');
    var repository = ProductRepository.atPath(databasePath);
    addTearDown(() async {
      await repository.close();
      await deleteDatabase(databasePath);
      await workspace.delete();
    });

    Future<void> waitFor(Finder finder) async {
      for (var attempt = 0; attempt < 50; attempt++) {
        if (finder.evaluate().isNotEmpty) return;
        await tester.pump(const Duration(milliseconds: 100));
      }
      final errors = tester
          .widgetList<InputDecorator>(find.byType(InputDecorator))
          .map((input) => input.decoration.errorText)
          .whereType<String>()
          .toList();
      expect(finder, findsWidgets, reason: 'Active form errors: $errors');
    }

    Future<void> openApp() async {
      await tester.pumpWidget(ShelfStockApp(repository: repository));
      await tester.pumpAndSettle();
    }

    Future<void> tap(String label, {bool last = false}) async {
      final match = find.text(label);
      final button = last ? match.last : match.first;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Future<void> enter(int index, String value) async {
      final field = find.byType(TextFormField).at(index);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await openApp();
    await tap('Search');
    expect(find.text('Enter a barcode.'), findsOneWidget);

    await enter(0, '001234');
    await tap('Search');
    expect(
      find.text('Product not found. Would you like to add a new product?'),
      findsOneWidget,
    );
    await tap('Add product', last: true);
    expect(find.text('001234'), findsOneWidget);
    await tap('Save');
    expect(
      find.text('This field is required.', skipOffstage: false),
      findsAtLeastNWidgets(1),
    );
    await enter(1, 'Coffee');
    await enter(2, 'Pantry');
    await enter(3, '24,95');
    await enter(4, '20');
    await enter(5, '-1');
    await tap('Save');
    expect(find.text('Enter a non-negative whole number.'), findsOneWidget);
    final stockField = find.byType(TextFormField).at(5);
    tester.widget<TextFormField>(stockField).controller!.clear();
    await tester.pumpAndSettle();
    await tap('Save');
    await waitFor(find.text('Stock not specified'));
    final first = await repository.find('001234');
    expect(first, isNotNull);
    expect(first!.stock, isNull);
    expect(first.price, 29.94);

    await tap('Add product');
    await enter(0, '001234');
    await enter(1, 'Duplicate');
    await enter(2, 'Pantry');
    await enter(3, '1');
    await tap('Save');
    await waitFor(
      find.text(
        'This barcode already belongs to a product.',
        skipOffstage: false,
      ),
    );
    expect((await repository.list()).length, 1);
    expect(
      find.text(
        'This barcode already belongs to a product.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    await tap('Cancel');

    await enter(0, '001234');
    await tap('Search');
    await waitFor(find.text('Search results'));
    expect(find.text('Coffee'), findsOneWidget);
    await tap('Edit');
    expect(find.text('Edit product'), findsOneWidget);
    await enter(0, '000987');
    await enter(1, 'Ground coffee');
    await enter(5, '12');
    await tap('Save');
    await waitFor(find.text('Ground coffee'));
    expect(find.text('In stock: 12'), findsOneWidget);
    expect(await repository.find('001234'), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await repository.close();
    repository = ProductRepository.atPath(databasePath);
    await openApp();
    await waitFor(find.text('Ground coffee'));
    await tap('Delete');
    expect(find.text('Delete product?'), findsOneWidget);
    await tap('Cancel');
    expect(await repository.find('000987'), isNotNull);
    await tap('Delete');
    await tap('Delete', last: true);
    await waitFor(
      find.text('Inventory is empty. Add a product to get started.'),
    );
    expect(await repository.list(), isEmpty);
  });
}
