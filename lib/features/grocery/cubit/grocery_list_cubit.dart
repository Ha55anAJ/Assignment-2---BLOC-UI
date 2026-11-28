import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/grocery_repository.dart';
import '../models/grocery_item.dart';
import 'grocery_list_state.dart';

class GroceryListCubit extends Cubit<GroceryListState> {
  GroceryListCubit(this._repository) : super(const GroceryListLoading());

  final GroceryRepository _repository;

  Future<void> loadItems() async {
    emit(const GroceryListLoading());
    await _refresh();
  }

  Future<void> addItem(GroceryItem item) =>
      _run(() => _repository.insertItem(item));

  Future<void> updateItem(GroceryItem item) =>
      _run(() => _repository.updateItem(item));

  Future<void> toggleBought(GroceryItem item) =>
      _run(() => _repository.updateItem(item.copyWith(bought: !item.bought)));

  Future<void> deleteItem(GroceryItem item) =>
      _run(() => _repository.deleteItem(item.id!));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      emit(GroceryListError(error.toString()));
      return;
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      final items = await _repository.items();
      emit(items.isEmpty ? const GroceryListEmpty() : GroceryListLoaded(items));
    } catch (error) {
      emit(GroceryListError(error.toString()));
    }
  }
}
