import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/grocery_list_cubit.dart';
import '../cubit/grocery_list_state.dart';
import '../models/grocery_item.dart';
import 'grocery_item_form_page.dart';

class GroceryListPage extends StatelessWidget {
  const GroceryListPage({super.key});

  // A method that launches the GroceryItemFormPage and awaits the result from
  // Navigator.pop.
  Future<void> _openForm(BuildContext context, {GroceryItem? item}) async {
    final cubit = context.read<GroceryListCubit>();

    // Navigator.push returns a Future that completes after calling
    // Navigator.pop on the form screen.
    final result = await Navigator.push(
      context,
      MaterialPageRoute<GroceryItem>(
        builder: (context) => GroceryItemFormPage(item: item),
      ),
    );

    if (result == null) return;
    if (item == null) {
      await cubit.addItem(result);
    } else {
      await cubit.updateItem(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grocery List')),
      body: BlocBuilder<GroceryListCubit, GroceryListState>(
        builder: (context, state) {
          return switch (state) {
            GroceryListLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            GroceryListEmpty() => const Center(
              child: Text('No items yet. Tap + to add one.'),
            ),
            GroceryListError(:final message) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Something went wrong', key: const Key('errorTitle')),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(message, textAlign: TextAlign.center),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<GroceryListCubit>().loadItems(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            GroceryListLoaded(:final items) => ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 4,
                  ),
                  child: Card(
                    child: ListTile(
                      leading: Checkbox(
                        key: Key('bought_${item.id}'),
                        value: item.bought,
                        onChanged: (_) =>
                            context.read<GroceryListCubit>().toggleBought(item),
                      ),
                      title: Text(
                        item.name,
                        style: TextStyle(
                          decoration: item.bought
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      subtitle: Text('Qty ${item.quantity} · ${item.category}'),
                      trailing: IconButton(
                        key: Key('delete_${item.id}'),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete',
                        onPressed: () =>
                            context.read<GroceryListCubit>().deleteItem(item),
                      ),
                      onTap: () => _openForm(context, item: item),
                    ),
                  ),
                );
              },
            ),
          };
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add item',
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
