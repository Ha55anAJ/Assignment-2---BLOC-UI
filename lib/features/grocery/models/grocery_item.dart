import 'package:equatable/equatable.dart';

class GroceryItem extends Equatable {
  final int? id;
  final String name;
  final int quantity;
  final String category;
  final bool bought;

  const GroceryItem({
    this.id,
    required this.name,
    required this.quantity,
    required this.category,
    this.bought = false,
  });

  GroceryItem copyWith({
    int? id,
    String? name,
    int? quantity,
    String? category,
    bool? bought,
  }) {
    return GroceryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
      bought: bought ?? this.bought,
    );
  }

  // Convert a GroceryItem into a Map. The keys must correspond to the names
  // of the columns in the database.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'category': category,
      'bought': bought ? 1 : 0,
    };
  }

  // Implement toString to make it easier to see information about
  // each item when using the print statement.
  @override
  String toString() {
    return 'GroceryItem{id: $id, name: $name, quantity: $quantity, '
        'category: $category, bought: $bought}';
  }

  @override
  List<Object?> get props => [id, name, quantity, category, bought];
}

const groceryCategories = [
  'Produce',
  'Dairy',
  'Bakery',
  'Meat',
  'Pantry',
  'Household',
  'Other',
];
