import 'package:catering_app/screens/OrderPlacementScreen.dart';
import 'package:catering_app/screens/manage_menu_items_screen.dart';
import 'package:flutter/material.dart';
import 'package:catering_app/models/menu-item.dart';
import 'package:catering_app/widgets/menu_each_item.dart';
import 'package:catering_app/data/menu-items_repository.dart';

class MenuItemsScreen extends StatefulWidget {
  const MenuItemsScreen({
    super.key,
    this.title,
    this.plateId, // NEW: Pass plate ID instead of menu Items list
    this.menuItems, // Keep for favorites screen
    required this.onToggleFavorite,
  });

  final String? title;
  final String? plateId; // NEW: plate ID for filtering
  final List<MenuItem>? menuItems; // Optional: only for favorites
  final void Function(MenuItem menuItem) onToggleFavorite;

  @override
  State<MenuItemsScreen> createState() => _MenuItemsScreenState();
}

class _MenuItemsScreenState extends State<MenuItemsScreen> {
  List<MenuItem> _addedOnlyMenuItems = [];


  // Navigate to global Manage MenuItems screen
  Future<void> _openManageMenuItems() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => ManageMenuItemsScreen(plateId: widget.plateId),
      ),
    );
    // Stream will auto-update, no need to pop
  }

  Future<void> _openPlaceOrder(List<MenuItem> menuItems) async {
    final orderMenuItems = [
      ...menuItems,
      ..._addedOnlyMenuItems,
    ];

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => OrderPlacementScreen(
          plateTitle: widget.title ?? 'Plate',
          menuItems: orderMenuItems,
        ),
      ),
    );
  }

  Widget _buildContent(List<MenuItem> menuItems) {
    if (menuItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.restaurant_menu,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              widget.plateId != null
                  ? "No items in this plate"
                  : "No favorite items yet",
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            if (widget.plateId != null)
              TextButton.icon(
                onPressed: _openManageMenuItems,
                icon: const Icon(Icons.add),
                label: const Text('Add Items'),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: menuItems.length,
      itemBuilder: (ctx, index) => MenuEachItem(
        menuItem: menuItems[index],
        onSelectMenuItem: (menuItem) {}, // No action needed as details screen is removed
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // If this is a favorites screen (no plateId), use the provided menu Items list
    if (widget.plateId == null && widget.menuItems != null) {
      final content = _buildContent(widget.menuItems!);
      
      if (widget.title == null) return content;

      return Scaffold(
        appBar: AppBar(
          title: Text(widget.title!),
        ),
        body: content,
      );
    }

    // For plate screens, use StreamBuilder to watch menu items
    return StreamBuilder<List<MenuItem>>(
      stream: MenuItemsRepository.instance.watchMenuItems(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.title ?? 'Menu Items'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.restaurant_menu),
                  tooltip: 'Manage Menu Items',
                  onPressed: _openManageMenuItems,
                ),
              ],
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.title ?? 'Menu Items'),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }

        final allMenuItems = snapshot.data ?? [];
        
        // Filter menu items by plate
        final plateMenuItems = widget.plateId != null
            ? allMenuItems.where((menuItem) => 
                menuItem.plates.contains(widget.plateId)).toList()
            : allMenuItems;

        final content = _buildContent(plateMenuItems);

        if (widget.title == null) return content;

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title!),
            actions: [
              IconButton(
                icon: const Icon(Icons.restaurant_menu),
                tooltip: 'Manage Menu Items',
                onPressed: _openManageMenuItems,
              ),
            ],
          ),
          body: content,
          bottomNavigationBar: plateMenuItems.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: const Text(
                        "Place Order",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => _openPlaceOrder(plateMenuItems),
                    ),
                  ),
                ),
              ),
        );
      },
    );
  }
}