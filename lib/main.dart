import 'package:flutter/widgets.dart';

import 'app.dart';
import 'features/grocery/data/grocery_database.dart';
import 'features/grocery/data/grocery_repository.dart';

void main() async {
  // Avoid errors caused by flutter upgrade.
  // Importing 'package:flutter/widgets.dart' is required.
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openGroceryDatabase();

  runApp(GroceryApp(repository: GroceryRepository(database)));
}
