import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_list/features/grocery/cubit/grocery_list_state.dart';
import 'package:grocery_list/features/grocery/view/grocery_list_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_grocery_list_cubit.dart';

void main() {
  testWidgets('loaded grocery list matches the golden file', (tester) async {
    final cubit = MockGroceryListCubit();
    when(() => cubit.state).thenReturn(const GroceryListLoaded(seededItems));

    await tester.binding.setSurfaceSize(const Size(400, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(buildGroceryListPage(cubit));

    await expectLater(
      find.byType(GroceryListPage),
      matchesGoldenFile('goldens/grocery_list_loaded.png'),
    );
  });
}
