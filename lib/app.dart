import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/grocery/cubit/grocery_list_cubit.dart';
import 'features/grocery/data/grocery_repository.dart';
import 'features/grocery/view/grocery_list_page.dart';

class GroceryApp extends StatelessWidget {
  const GroceryApp({super.key, required this.repository});

  final GroceryRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Grocery List',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: BlocProvider(
        create: (_) => GroceryListCubit(repository)..loadItems(),
        child: const GroceryListPage(),
      ),
    );
  }
}
