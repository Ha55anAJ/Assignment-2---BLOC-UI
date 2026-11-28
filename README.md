# Grocery List — Offline-First App & Testing

A Flutter Grocery List that works fully offline. Each item has a name, quantity
and category. You can add, edit, mark as bought and delete items. Data is stored
locally with **sqflite**, so it survives the app being fully closed and reopened.
State management uses **Cubit** (`flutter_bloc`).

## Structure

```
lib/
  main.dart                      opens the sqflite database, runs the app
  app.dart                       MaterialApp + BlocProvider
  features/grocery/
    models/grocery_item.dart     GroceryItem with toMap()
    data/grocery_database.dart   openDatabase + CREATE TABLE
    data/grocery_repository.dart insert / query / update / delete
    cubit/                       GroceryListCubit + loading/loaded/empty/error states
    view/grocery_list_page.dart  list screen (all four states)
    view/grocery_item_form_page.dart  add/edit form with validation
test/
  features/grocery/data/         unit tests against a real sqflite (ffi) database
  features/grocery/view/         widget tests (mocked cubit) and golden test
  helpers/                       MockGroceryListCubit and seeded items
docs/golden-test/                golden failure/pass evidence
```

The code follows these docs:
[Persist data with SQLite](https://docs.flutter.dev/cookbook/persistence/sqlite),
[Build a form with validation](https://docs.flutter.dev/cookbook/forms/validation),
[Return data from a screen](https://docs.flutter.dev/cookbook/navigation/returning-data),
[An introduction to widget testing](https://docs.flutter.dev/cookbook/testing/widget/introduction),
[sqflite testing](https://github.com/tekartik/sqflite/blob/master/sqflite/doc/testing.md),
[bloc_test](https://pub.dev/packages/bloc_test) and the
[bloc library docs](https://bloclibrary.dev).

## Running

```bash
flutter pub get
flutter run
flutter analyze
flutter test
```

## Tests

**Part A, unit tests** (`grocery_repository_test.dart`): these run against a real
sqflite database through `sqflite_common_ffi`, with no mocks. They cover adding an
item, marking it as bought, deleting it, and rejecting an empty name (on insert
and update, and checking nothing gets stored). One more test closes and reopens a
database file to check that data persists.

**Part B, widget tests** (`grocery_list_page_test.dart`): these use a
`MockCubit` from `bloc_test`, so they never touch the database. They cover the
loading, loaded, empty and error states (including Retry). The mark-as-bought test
taps the checkbox and checks that the checkbox is ticked and the name is struck
through.

**Part C, golden test** (`grocery_list_page_golden_test.dart`): this renders the
loaded list with three seeded items and compares it with
`goldens/grocery_list_loaded.png`. To regenerate the golden, run
`flutter test --update-goldens`.

Demonstrating a failure (see the commit history and `docs/golden-test/`):

1. Commit *"Break list padding on purpose…"* changes the card's horizontal padding
   from 8 to 24. The golden test then fails with
   `Pixel test failed, 20.13%, 48302px diff detected`
   (`1-failing-run.txt`). Flutter writes the diff images, which are copied to
   `docs/golden-test/` (`*_masterImage.png`, `*_testImage.png`,
   `*_isolatedDiff.png`, `*_maskedDiff.png`).
2. Commit *"Revert list padding…"* puts the padding back to 8, and the test passes
   again (`2-passing-run.txt`).
