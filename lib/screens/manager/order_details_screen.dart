import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:catering_app/models/order.dart';
import 'package:catering_app/models/menu-item.dart';
import 'package:catering_app/data/orders_repository.dart';
import 'package:catering_app/data/menu-items_repository.dart';

class OrderDetailsScreen extends StatefulWidget {
  final Order order;
  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late Order _order;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _refreshOrder();
  }

  Future<void> _refreshOrder() async {
    final updated = await OrdersRepository.instance.getOrderById(_order.id);
    if (updated != null && mounted) {
      setState(() {
        _order = updated;
      });
    }
  }

  Future<void> _updateOrderStatus(OrderStatus newStatus) async {
    final isDeleting = newStatus == OrderStatus.rejected;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isDeleting ? 'Delete Order?' : 'Accept Order?',
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          isDeleting
              ? 'This order will be permanently deleted from the system. This action cannot be undone.'
              : 'This order will be sent to the chef for preparation.',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDeleting ? Colors.red : Colors.green,
            ),
            child: Text(isDeleting ? 'Delete' : 'Accept'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (isDeleting) {
        await OrdersRepository.instance.deleteOrder(_order.id);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order deleted successfully'),
              backgroundColor: Colors.red,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        await OrdersRepository.instance.updateOrderStatus(_order.id, newStatus);
        await _refreshOrder();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order accepted and sent to chef'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }
  }

  Future<void> _editMenuItemPrice(MenuItem menuItem) async {
    final priceController = TextEditingController(
      text: menuItem.pricePerPlate.toStringAsFixed(0),
    );

    final newPrice = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Price - ${menuItem.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: priceController,
              decoration: const InputDecoration(
                labelText: 'Price per Plate',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(priceController.text);
              if (price != null && price > 0) {
                Navigator.pop(ctx, price);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    priceController.dispose();

    if (newPrice != null) {
      await _updateMenuItemPrice(menuItem.id, newPrice);
    }
  }

  Future<void> _updateMenuItemPrice(String menuItemId, double newPrice) async {
    try {
      // Update the menu item in the order's menu items list
      final updatedMenuItems = _order.menuItems.map((m) {
        if (m.id == menuItemId) {
          return MenuItem(
            id: m.id,
            plates: m.plates,
            name: m.name,
            // imageUrl: m.imageUrl,
            // ingredients: m.ingredients,
            // steps: m.steps,
            // isGlutenFree: m.isGlutenFree,
            // isLactoseFree: m.isLactoseFree,
            // isVegan: m.isVegan,
            // isVegetarian: m.isVegetarian,
            pricePerPlate: newPrice,
          );
        }
        return m;
      }).toList();

      // Recalculate total amount
      final menuItemsTotal = updatedMenuItems.fold<double>(
        0.0,
        (sum, menuItem) => sum + (menuItem.pricePerPlate),
      ) * _order.guestCount;

      final customTotal = _order.customItems.fold<double>(
        0.0,
        (sum, item) => sum + item.total,
      );

      final newTotalAmount = menuItemsTotal + customTotal + _order.extraCharges - _order.discount;

      // Update in Firestore
      await OrdersRepository.instance.updateMenuItemPriceAndTotal(
        _order.id,
        updatedMenuItems,
        newTotalAmount,
      );

      await _refreshOrder();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Price updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating price: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editTotalAmount() async {
    final amountController = TextEditingController(
      text: _order.totalAmount.toStringAsFixed(0),
    );

    final newTotal = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Total Amount'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: amountController,
              decoration: const InputDecoration(
                labelText: 'Total Amount',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text);
              if (amount != null && amount >= 0) {
                Navigator.pop(ctx, amount);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    amountController.dispose();

    if (newTotal != null) {
      try {
        await OrdersRepository.instance.updateTotalAmount(_order.id, newTotal);
        await _refreshOrder();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Total amount updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating total: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _showAddMenuItemsDialog() async {
    final currentMenuItemIds = _order.menuItems.map((m) => m.id).toSet();
    final allMenuItems = await MenuItemsRepository.instance.getAllMenuItems();
    final remainingMenuItems = allMenuItems
        .where((m) => !currentMenuItemIds.contains(m.id))
        .toList();

    if (!mounted) return;

    final selectedMenuItems = await showDialog<List<MenuItem>>(
      context: context,
      builder: (ctx) => _AddMenuItemsDialog(availableMenuItems: remainingMenuItems),
    );

    if (selectedMenuItems != null && selectedMenuItems.isNotEmpty) {
      await _addMenuItemsToOrder(selectedMenuItems);
    }
  }

  Future<void> _addMenuItemsToOrder(List<MenuItem> newMenuItems) async {
    try {
      await OrdersRepository.instance.addMenuItemsToOrder(_order.id, newMenuItems);
      await _refreshOrder();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${newMenuItems.length} item(s) added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding items: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeMenuItemFromOrder(MenuItem menuItem) async {
    if (_order.menuItems.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot remove the last item from order'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Menu Item?'),
        content: Text('Remove "${menuItem.name}" from this order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await OrdersRepository.instance.removeMenuItemFromOrder(_order.id, menuItem.id);
        await _refreshOrder();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Menu item removed successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error removing item: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Color _getStatusColor(MenuItemStatus status) {
    switch (status) {
      case MenuItemStatus.notStarted:
        return Colors.grey;
      case MenuItemStatus.preparing:
        return Colors.orange;
      case MenuItemStatus.prepared:
        return Colors.green;
    }
  }

  String _getStatusText(MenuItemStatus status) {
    switch (status) {
      case MenuItemStatus.notStarted:
        return 'Not Started';
      case MenuItemStatus.preparing:
        return 'Preparing';
      case MenuItemStatus.prepared:
        return 'Prepared';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshOrder,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: _order.status == OrderStatus.accepted
                      ? Colors.green.shade50
                      : _order.status == OrderStatus.rejected
                          ? Colors.red.shade50
                          : Colors.amber.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          _order.status == OrderStatus.accepted
                              ? Icons.check_circle
                              : _order.status == OrderStatus.rejected
                                  ? Icons.cancel
                                  : Icons.pending,
                          color: _order.status == OrderStatus.accepted
                              ? Colors.green
                              : _order.status == OrderStatus.rejected
                                  ? Colors.red
                                  : Colors.amber,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Status: ${_order.status.toString().split('.').last.toUpperCase()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                _infoTile('Plate', _order.plateTitle),
                _infoTile(
                  'Date',
                  DateFormat('dd MMM yyyy | hh:mm a').format(_order.functionDate),
                ),
                _infoTile('Guests', _order.guestCount.toString()),
                _infoTile('Venue', _order.venue),
                _infoTile(
                  'Contact',
                  '${_order.contactName} (${_order.contactPhone})',
                ),
                if (_order.managerName.isNotEmpty)
                  _infoTile('Manager', _order.managerName),

                const Divider(height: 30),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Menu Items',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                        fontSize: 18,
                      ),
                    ),
                    if (_order.status == OrderStatus.pending ||
                        _order.status == OrderStatus.accepted)
                      TextButton.icon(
                        onPressed: _showAddMenuItemsDialog,
                        icon: const Icon(Icons.add_circle, size: 20),
                        label: const Text('Add Items'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.green,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                ..._order.menuItems.asMap().entries.map((entry) {
                  final menuItem = entry.value;
                  final progress = _order.menuItemProgress.firstWhere(
                    (mp) => mp.menuItemId == menuItem.id,
                    orElse: () => MenuItemProgress(
                      menuItemId: menuItem.id,
                      menuItemTitle: menuItem.name,
                    ),
                  );

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(menuItem.name),
                      subtitle: Row(
                        children: [
                          Text(
                            'Rs. ${menuItem.pricePerPlate.toStringAsFixed(0)} / plate',
                          ),
                          if (_order.status == OrderStatus.accepted ||
                              _order.status == OrderStatus.inProgress) ...[
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _editMenuItemPrice(menuItem),
                              child: const Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(progress.status),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getStatusText(progress.status),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (_order.status == OrderStatus.pending)
                            IconButton(
                              icon: const Icon(Icons.remove_circle, color: Colors.red),
                              onPressed: () => _removeMenuItemFromOrder(menuItem),
                            ),
                        ],
                      ),
                    ),
                  );
                }),

                if (_order.customItems.isNotEmpty) ...[
                  const Divider(height: 30),
                  const Text(
                    'Custom Items',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._order.customItems.map((c) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text('${c.name} x${c.quantity}'),
                          trailing: Text(
                            'Rs. ${c.total.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      )),
                ],

                const Divider(height: 30),

                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        if (_order.extraCharges > 0)
                          _summaryRow('Extra Charges', _order.extraCharges),
                        if (_order.discount > 0)
                          _summaryRow('Discount', -_order.discount),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Amount:',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  'Rs. ${_order.totalAmount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: _editTotalAmount,
                                  child: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                if (_order.notes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Notes:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(_order.notes),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (_order.status == OrderStatus.pending)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateOrderStatus(OrderStatus.rejected),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('DELETE'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateOrderStatus(OrderStatus.accepted),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('ACCEPT'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.blue,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.blue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            'Rs. ${amount.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// Dialog for selecting menu items to add
class _AddMenuItemsDialog extends StatefulWidget {
  final List<MenuItem> availableMenuItems;

  const _AddMenuItemsDialog({required this.availableMenuItems});

  @override
  State<_AddMenuItemsDialog> createState() => _AddMenuItemsDialogState();
}

class _AddMenuItemsDialogState extends State<_AddMenuItemsDialog> {
  final Set<String> _selectedMenuItemIds = {};

  Future<void> _createCustomMenuItem() async {
    final result = await showDialog<MenuItem>(
      context: context,
      builder: (ctx) => const _CreateCustomMenuItemDialog(),
    );

    if (result != null) {
      setState(() {
        widget.availableMenuItems.add(result);
        _selectedMenuItemIds.add(result.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Menu Items to Order'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              child: OutlinedButton.icon(
                onPressed: _createCustomMenuItem,
                icon: const Icon(Icons.add),
                label: const Text('Create Custom Item'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),

            if (widget.availableMenuItems.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No items available. Create a custom one!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.availableMenuItems.length,
                  itemBuilder: (ctx, index) {
                    final menuItem = widget.availableMenuItems[index];
                    final isSelected = _selectedMenuItemIds.contains(menuItem.id);

                    return CheckboxListTile(
                      title: Text(menuItem.name),
                      subtitle: Text(
                        'Rs. ${menuItem.pricePerPlate.toStringAsFixed(0)} / plate',
                      ),
                      value: isSelected,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedMenuItemIds.add(menuItem.id);
                          } else {
                            _selectedMenuItemIds.remove(menuItem.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedMenuItemIds.isEmpty
              ? null
              : () {
                  final selectedMenuItems = widget.availableMenuItems
                      .where((m) => _selectedMenuItemIds.contains(m.id))
                      .toList();
                  Navigator.pop(context, selectedMenuItems);
                },
          child: Text('Add ${_selectedMenuItemIds.length} Item(s)'),
        ),
      ],
    );
  }
}

// Dialog for creating custom menu item
class _CreateCustomMenuItemDialog extends StatefulWidget {
  const _CreateCustomMenuItemDialog();

  @override
  State<_CreateCustomMenuItemDialog> createState() => _CreateCustomMenuItemDialogState();
}

class _CreateCustomMenuItemDialogState extends State<_CreateCustomMenuItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController(text: '120');

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }
  void _createMenuItem() {
    if (!_formKey.currentState!.validate()) return;

    final price = double.tryParse(_priceController.text) ?? 120.0;

    final menuItem = MenuItem(
      id: const Uuid().v4(),
      plates: ['custom'],
      name: _nameController.text.trim(),
      // imageUrl: '',
      // ingredients: [],
      // steps: [],
      // isGlutenFree: false,
      // isLactoseFree: false,
      // isVegan: false,
      // isVegetarian: false,
      pricePerPlate: price,
    );

    Navigator.pop(context, menuItem);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Custom Menu Item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Item Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.restaurant),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price per Plate *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                final price = double.tryParse(v);
                if (price == null || price <= 0) return 'Invalid price';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _createMenuItem,
          child: const Text('Create'),
        ),
      ],
    );
  }
}
