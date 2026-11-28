import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_list/features/grocery/cubit/grocery_list_state.dart';
import 'package:grocery_list/features/grocery/models/grocery_item.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_grocery_list_cubit.dart';

void main() {
  late MockGroceryListCubit cubit;

  setUpAll(() {
    registerFallbackValue(seededItems.first);
  });

  setUp(() {
    // Create a mock instance
    cubit = MockGroceryListCubit();
  });

  group('GroceryListPage', () {
    testWidgets('shows a progress indicator while loading', (tester) async {
      when(() => cubit.state).thenReturn(const GroceryListLoading());

      // Create the widget by telling the tester to build it.
      await tester.pumpWidget(buildGroceryListPage(cubit));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows every item when loaded', (tester) async {
      when(() => cubit.state).thenReturn(const GroceryListLoaded(seededItems));

      await tester.pumpWidget(buildGroceryListPage(cubit));

      // Create the Finders.
      final milkFinder = find.text('Milk');
      final breadFinder = find.text('Bread');
      final applesFinder = find.text('Apples');

      // Use the `findsOneWidget` matcher provided by flutter_test to
      // verify that the Text widgets appear exactly once in the widget tree.
      expect(milkFinder, findsOneWidget);
      expect(breadFinder, findsOneWidget);
      expect(applesFinder, findsOneWidget);
    });

    testWidgets('shows an empty message when there are no items', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(const GroceryListEmpty());

      await tester.pumpWidget(buildGroceryListPage(cubit));

      expect(find.text('No items yet. Tap + to add one.'), findsOneWidget);
    });

    testWidgets('shows the error message and retries on tap', (tester) async {
      when(
        () => cubit.state,
      ).thenReturn(const GroceryListError('Database is locked'));
      when(() => cubit.loadItems()).thenAnswer((_) async {});

      await tester.pumpWidget(buildGroceryListPage(cubit));

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Database is locked'), findsOneWidget);

      await tester.tap(find.text('Retry'));

      verify(() => cubit.loadItems()).called(1);
    });

    testWidgets('tapping mark as bought updates the item in the UI', (
      tester,
    ) async {
      final states = StreamController<GroceryListState>();
      addTearDown(states.close);
      const milk = GroceryItem(
        id: 1,
        name: 'Milk',
        quantity: 2,
        category: 'Dairy',
      );

      // Stub the state stream
      whenListen(
        cubit,
        states.stream,
        initialState: const GroceryListLoaded([milk]),
      );
      when(() => cubit.toggleBought(any())).thenAnswer((invocation) async {
        final item = invocation.positionalArguments.first as GroceryItem;
        states.add(GroceryListLoaded([item.copyWith(bought: !item.bought)]));
      });

      await tester.pumpWidget(buildGroceryListPage(cubit));

      Checkbox checkbox() => tester.widget(find.byKey(const Key('bought_1')));
      Text title() => tester.widget(find.text('Milk'));

      expect(checkbox().value, isFalse);
      expect(title().style?.decoration, TextDecoration.none);

      await tester.tap(find.byKey(const Key('bought_1')));
      await tester.pump();

      verify(() => cubit.toggleBought(milk)).called(1);
      expect(checkbox().value, isTrue);
      expect(title().style?.decoration, TextDecoration.lineThrough);
    });
  });
}
