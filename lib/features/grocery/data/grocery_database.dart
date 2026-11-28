import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

const groceryItemsTable = 'grocery_items';

Future<Database> openGroceryDatabase({String? path}) async {
  // Open the database and store the reference.
  return openDatabase(
    // Set the path to the database. Note: Using the `join` function from the
    // `path` package is best practice to ensure the path is correctly
    // constructed for each platform.
    path ?? join(await getDatabasesPath(), 'grocery_database.db'),
    // When the database is first created, create a table to store items.
    onCreate: (db, version) {
      // Run the CREATE TABLE statement on the database.
      return db.execute(
        'CREATE TABLE $groceryItemsTable(id INTEGER PRIMARY KEY, name TEXT, '
        'quantity INTEGER, category TEXT, bought INTEGER)',
      );
    },
    // Set the version. This executes the onCreate function and provides a
    // path to perform database upgrades and downgrades.
    version: 1,
  );
}
