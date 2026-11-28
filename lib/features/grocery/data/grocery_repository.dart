import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../models/grocery_item.dart';
import 'grocery_database.dart';

class GroceryRepository {
  GroceryRepository(this.database);

  final Database database;

  // Define a function that inserts items into the database
  Future<int> insertItem(GroceryItem item) async {
    if (item.name.trim().isEmpty) {
      throw ArgumentError.value(item.name, 'name', 'Name cannot be empty');
    }

    // Get a reference to the database.
    final db = database;

    // Insert the GroceryItem into the correct table. You might also specify
    // the `conflictAlgorithm` to use in case the same item is inserted twice.
    //
    // In this case, replace any previous data.
    return db.insert(
      groceryItemsTable,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // A method that retrieves all the items from the grocery_items table.
  Future<List<GroceryItem>> items() async {
    // Get a reference to the database.
    final db = database;

    // Query the table for all the items.
    final List<Map<String, Object?>> itemMaps = await db.query(
      groceryItemsTable,
    );

    // Convert the list of each item's fields into a list of `GroceryItem`
    // objects.
    return [
      for (final {
            'id': id as int,
            'name': name as String,
            'quantity': quantity as int,
            'category': category as String,
            'bought': bought as int,
          }
          in itemMaps)
        GroceryItem(
          id: id,
          name: name,
          quantity: quantity,
          category: category,
          bought: bought == 1,
        ),
    ];
  }

  Future<void> updateItem(GroceryItem item) async {
    if (item.name.trim().isEmpty) {
      throw ArgumentError.value(item.name, 'name', 'Name cannot be empty');
    }

    // Get a reference to the database.
    final db = database;

    // Update the given GroceryItem.
    await db.update(
      groceryItemsTable,
      item.toMap(),
      // Ensure that the GroceryItem has a matching id.
      where: 'id = ?',
      // Pass the GroceryItem's id as a whereArg to prevent SQL injection.
      whereArgs: [item.id],
    );
  }

  Future<void> deleteItem(int id) async {
    // Get a reference to the database.
    final db = database;

    // Remove the GroceryItem from the database.
    await db.delete(
      groceryItemsTable,
      // Use a `where` clause to delete a specific item.
      where: 'id = ?',
      // Pass the GroceryItem's id as a whereArg to prevent SQL injection.
      whereArgs: [id],
    );
  }
}
