import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_list/features/grocery/cubit/grocery_list_cubit.dart';
import 'package:grocery_list/features/grocery/cubit/grocery_list_state.dart';
import 'package:grocery_list/features/grocery/models/grocery_item.dart';
import 'package:grocery_list/features/grocery/view/grocery_list_page.dart';

class MockGroceryListCubit extends MockCubit<GroceryListState>
    implements GroceryListCubit {}

const seededItems = [
  GroceryItem(id: 1, name: 'Milk', quantity: 2, category: 'Dairy'),
  GroceryItem(id: 2, name: 'Bread', quantity: 1, category: 'Bakery'),
  GroceryItem(
    id: 3,
    name: 'Apples',
    quantity: 6,
    category: 'Produce',
    bought: true,
  ),
];

Widget buildGroceryListPage(GroceryListCubit cubit) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.green)),
    home: BlocProvider<GroceryListCubit>.value(
      value: cubit,
      child: const GroceryListPage(),
    ),
  );
}
