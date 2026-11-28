import 'package:flutter/material.dart';

import '../models/grocery_item.dart';

class GroceryItemFormPage extends StatefulWidget {
  const GroceryItemFormPage({super.key, this.item});

  final GroceryItem? item;

  @override
  State<GroceryItemFormPage> createState() => _GroceryItemFormPageState();
}

// Define a corresponding State class.
// This class holds data related to the form.
class _GroceryItemFormPageState extends State<GroceryItemFormPage> {
  // Create a global key that uniquely identifies the Form widget
  // and allows validation of the form.
  //
  // Note: This is a `GlobalKey<FormState>`,
  // not a GlobalKey<_GroceryItemFormPageState>.
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late String _category;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _quantityController = TextEditingController(
      text: '${widget.item?.quantity ?? 1}',
    );
    _category = widget.item?.category ?? groceryCategories.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit item' : 'Add item')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        // Build a Form widget using the _formKey created above.
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                key: const Key('nameField'),
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                // The validator receives the text that the user has entered.
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              TextFormField(
                key: const Key('quantityField'),
                controller: _quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
                // The validator receives the text that the user has entered.
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  if (quantity == null || quantity < 1) {
                    return 'Please enter a quantity of at least 1';
                  }
                  return null;
                },
              ),
              DropdownButtonFormField<String>(
                key: const Key('categoryField'),
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final category in groceryCategories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) => setState(() => _category = value!),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: ElevatedButton(
                  key: const Key('saveButton'),
                  onPressed: () {
                    // Validate returns true if the form is valid, or false otherwise.
                    if (_formKey.currentState!.validate()) {
                      final item = GroceryItem(
                        id: widget.item?.id,
                        name: _nameController.text.trim(),
                        quantity: int.parse(_quantityController.text),
                        category: _category,
                        bought: widget.item?.bought ?? false,
                      );
                      // Close the screen and return the item as the result.
                      Navigator.pop(context, item);
                    }
                  },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
