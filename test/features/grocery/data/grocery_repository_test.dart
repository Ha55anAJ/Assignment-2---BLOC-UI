import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_list/features/grocery/data/grocery_database.dart';
import 'package:grocery_list/features/grocery/data/grocery_repository.dart';
import 'package:grocery_list/features/grocery/models/grocery_item.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

/// Initialize sqflite for test.
void sqfliteTestInit() {
  // Initialize ffi implementation
  sqfliteFfiInit();
  // Set global factory
  databaseFactory = databaseFactoryFfi;
}

const milk = GroceryItem(name: 'Milk', quantity: 2, category: 'Dairy');

void main() {
  sqfliteTestInit();

  late Database db;
  late GroceryRepository repository;

  setUp(() async {
    db = await openGroceryDatabase(path: inMemoryDatabasePath);
    repository = GroceryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('GroceryRepository', () {
    test('starts with no items', () async {
      expect(await repository.items(), isEmpty);
    });

    test('insertItem stores the item in the database', () async {
      final id = await repository.insertItem(milk);

      expect(await repository.items(), [milk.copyWith(id: id)]);
    });

    test('updateItem marks an item as bought', () async {
      final id = await repository.insertItem(milk);

      await repository.updateItem(milk.copyWith(id: id, bought: true));

      expect((await repository.items()).single.bought, isTrue);
    });

    test('deleteItem removes the item from the database', () async {
      final id = await repository.insertItem(milk);

      await repository.deleteItem(id);

      expect(await repository.items(), isEmpty);
    });

    test('insertItem rejects an empty name', () async {
      expect(
        () => repository.insertItem(milk.copyWith(name: '   ')),
        throwsArgumentError,
      );
    });

    test('an item with an empty name is not stored', () async {
      await expectLater(
        () => repository.insertItem(milk.copyWith(name: '')),
        throwsArgumentError,
      );

      expect(await repository.items(), isEmpty);
    });

    test('updateItem rejects an empty name', () async {
      final id = await repository.insertItem(milk);

      expect(
        () => repository.updateItem(milk.copyWith(id: id, name: '')),
        throwsArgumentError,
      );
    });
  });

  test('items persist after the database is closed and reopened', () async {
    final dir = await Directory.systemTemp.createTemp('grocery_test');
    final path = p.join(dir.path, 'grocery_database.db');

    final firstDb = await openGroceryDatabase(path: path);
    await GroceryRepository(firstDb).insertItem(milk);
    await firstDb.close();

    final reopenedDb = await openGroceryDatabase(path: path);
    final items = await GroceryRepository(reopenedDb).items();
    await reopenedDb.close();
    await dir.delete(recursive: true);

    expect(items.single.name, 'Milk');
  });
}
