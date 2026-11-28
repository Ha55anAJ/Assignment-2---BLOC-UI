import 'package:equatable/equatable.dart';

import '../models/grocery_item.dart';

sealed class GroceryListState extends Equatable {
  const GroceryListState();

  @override
  List<Object?> get props => [];
}

final class GroceryListLoading extends GroceryListState {
  const GroceryListLoading();
}

final class GroceryListLoaded extends GroceryListState {
  const GroceryListLoaded(this.items);

  final List<GroceryItem> items;

  @override
  List<Object?> get props => [items];
}

final class GroceryListEmpty extends GroceryListState {
  const GroceryListEmpty();
}

final class GroceryListError extends GroceryListState {
  const GroceryListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
