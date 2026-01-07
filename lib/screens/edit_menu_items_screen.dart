// lib/screens/edit_menu_items_screen.dart
import 'package:flutter/material.dart';
import 'package:catering_app/models/menu-item.dart';

class EditMenuItemsScreen extends StatefulWidget {
  static const routeName = '/edit-menu-items';

  final String plateTitle;
  final List<MenuItem> menuItems;

  const EditMenuItemsScreen({
    super.key,
    required this.plateTitle,
    required this.menuItems,
  });

  @override
  State<EditMenuItemsScreen> createState() => _EditMenuItemsScreenState();
}

class _EditMenuItemsScreenState extends State<EditMenuItemsScreen> {
  late List<MenuItem> _editableMenuItems;

  /// Newly added menu Items Rs. €“ should NOT appear in MenuItemsScreen
  final List<MenuItem> _newMenuItems = [];

  @override
  void initState() {
    super.initState();
    _editableMenuItems = [...widget.menuItems];
  }

  void _removeItem(int index) {
    setState(() => _editableMenuItems.removeAt(index));
  }

  Future<void> _showAddItemDialog() async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '120');

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add new Item",style: TextStyle(color: Colors.green),),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl,style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Title",hintStyle: TextStyle(color: Colors.white))),
            const SizedBox(height: 8),
            TextField(controller: priceCtrl,style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Price"), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Add")),
        ],
      ),
    );

    if (res != true) return;

    final title = titleCtrl.text.trim();
    final price = double.tryParse(priceCtrl.text) ?? 0;

    if (title.isEmpty || price <= 0) return;

    final newMenuItem = MenuItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      plates: [],
      name: title,
      // imageUrl: "", // no network call Rs. †’ no crash
      //
      // ingredients: const [],
      // steps: const [],
      // isGlutenFree: false,
      // isVegan: false,
      // isVegetarian: false,
      // isLactoseFree: false,
      pricePerPlate: price,
    );

    setState(() {
      _editableMenuItems.add(newMenuItem);
      _newMenuItems.add(newMenuItem); // but return separately
    });
  }

  void _saveAndPop() {
    Navigator.of(context).pop({
      'updatedMenuItems': _editableMenuItems,
      'addedMenuItems': _newMenuItems,
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _saveAndPop();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text("Edit: ${widget.plateTitle}"),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _saveAndPop),
        ),
        body: ListView.builder(
          itemCount: _editableMenuItems.length,
          itemBuilder: (ctx, i) {
            final menuItem = _editableMenuItems[i];
            return ListTile(
              title: Text(menuItem.name),
              subtitle: Text("Rs. ${menuItem.pricePerPlate.toStringAsFixed(0)} / plate"),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _removeItem(i),
              ),
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddItemDialog,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
