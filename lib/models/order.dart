import 'package:cloud_firestore/cloud_firestore.dart';
import 'menu-item.dart';

/// 📊 ORDER STATUS
enum OrderStatus { 
  pending,      // Just placed, awaiting review
  accepted,     // Accepted by manager, sent to chef
  rejected,     // Rejected by manager
  inProgress,   // Chef is preparing
  completed     // All menu items prepared
}

/// 🍽️ MENU ITEM STATUS
enum MenuItemStatus { 
  notStarted,   // Not yet started
  preparing,    // Currently being prepared
  prepared      // Completed
}

/// 📋 MENU ITEM PROGRESS TRACKER
class MenuItemProgress {
  final String menuItemId;
  final String menuItemTitle;
  MenuItemStatus status;

  MenuItemProgress({
    required this.menuItemId,
    required this.menuItemTitle,
    this.status = MenuItemStatus.notStarted,
  });

  Map<String, dynamic> toMap() => {
        'menuItemId': menuItemId,
        'menuItemTitle': menuItemTitle,
        'status': status.name, // Use .name for cleaner serialization
      };

  factory MenuItemProgress.fromMap(Map<String, dynamic> map) {
    return MenuItemProgress(
      menuItemId: map['menuItemId'] ?? map['menuItemId'] ?? '', // Backward compatibility
      menuItemTitle: map['menuItemTitle'] ?? map['menuItemTitle'] ?? '', // Backward compatibility
      status: MenuItemStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MenuItemStatus.notStarted,
      ),
    );
  }

  MenuItemProgress copyWith({MenuItemStatus? status}) {
    return MenuItemProgress(
      menuItemId: menuItemId,
      menuItemTitle: menuItemTitle,
      status: status ?? this.status,
    );
  }
}

/// 🧾 CUSTOM ITEM
class CustomItem {
  final String name;
  final int quantity;
  final double pricePerPlate;

  CustomItem({
    required this.name,
    required this.quantity,
    required this.pricePerPlate,
  });

  double get total => quantity * pricePerPlate;

  Map<String, dynamic> toMap() => {
        'name': name,
        'quantity': quantity,
        'pricePerPlate': pricePerPlate,
      };

  factory CustomItem.fromMap(Map<String, dynamic> map) {
    return CustomItem(
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? 0,
      pricePerPlate: (map['pricePerPlate'] ?? 0).toDouble(),
    );
  }
}

/// 📦 ORDER
class Order {
  final String id;
  final String plateTitle;
  final DateTime functionDate;
  final String venue;
  final int guestCount;
  final String contactName;
  final String contactPhone;
  final String notes;
  final String managerName;
  final double budget;

  final double totalAmount;
  final double extraCharges;
  final double discount;
  final double finalAmount;

  final DateTime createdAt;
  final List<MenuItem> menuItems;
  final List<CustomItem> customItems;
  
  // NEW FIELDS
  final OrderStatus status;
  final List<MenuItemProgress> menuItemProgress;

  Order({
    required this.id,
    required this.plateTitle,
    required this.functionDate,
    required this.venue,
    required this.guestCount,
    required this.contactName,
    required this.contactPhone,
    required this.notes,
    this.managerName = '',
    required this.budget,
    required this.totalAmount,
    this.extraCharges = 0,
    this.discount = 0,
    double? finalAmount,
    required this.createdAt,
    required this.menuItems,
    required this.customItems,
    this.status = OrderStatus.pending,
    List<MenuItemProgress>? menuItemProgress,
  }) : 
    finalAmount = finalAmount ?? (totalAmount + extraCharges - discount),
    menuItemProgress = menuItemProgress ?? _initializeMenuItemProgress(menuItems);

  // Helper to initialize menu item progress from menu items
  static List<MenuItemProgress> _initializeMenuItemProgress(List<MenuItem> menuItems) {
    return menuItems.map((menuItem) => MenuItemProgress(
      menuItemId: menuItem.id,
      menuItemTitle: menuItem.name,
      status: MenuItemStatus.notStarted,
    )).toList();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'plateTitle': plateTitle,
      'functionDate': Timestamp.fromDate(functionDate),
      'venue': venue,
      'guestCount': guestCount,
      'contactName': contactName,
      'contactPhone': contactPhone,
      'notes': notes,
      'managerName': managerName,
      'budget': budget,
      'totalAmount': totalAmount,
      'extraCharges': extraCharges,
      'discount': discount,
      'finalAmount': finalAmount,
      'createdAt': Timestamp.fromDate(createdAt),
      'menuItems': menuItems.map((m) => m.toMap()).toList(),
      'customItems': customItems.map((c) => c.toMap()).toList(),
      'status': status.name,
      'menuItemProgress': menuItemProgress.map((mp) => mp.toMap()).toList(),
    };
  }

  factory Order.fromFirestore(String id, Map<String, dynamic> data) {
    final menuItemsData = data['menuItems'] ?? data['menuItems']; // Backward compatibility
    final menuItems = (menuItemsData as List?)
        ?.map((e) => MenuItem.fromMap(e))
        .toList() ?? [];

    // Load menu item progress if exists, otherwise initialize from menu items
    List<MenuItemProgress> loadedProgress;
    final progressData = data['menuItemProgress'] ?? data['menuItemProgress']; // Backward compatibility
    if (progressData != null) {
      loadedProgress = (progressData as List)
          .map((e) => MenuItemProgress.fromMap(e))
          .toList();
    } else {
      // For existing orders without menuItemProgress, create it
      loadedProgress = _initializeMenuItemProgress(menuItems);
    }

    return Order(
      id: id,
      plateTitle: data['plateTitle'] ?? '',
      functionDate: (data['functionDate'] as Timestamp).toDate(),
      venue: data['venue'] ?? '',
      guestCount: data['guestCount'] ?? 0,
      contactName: data['contactName'] ?? '',
      contactPhone: data['contactPhone'] ?? '',
      notes: data['notes'] ?? '',
      managerName: data['managerName'] ?? '',
      budget: (data['budget'] ?? 0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      extraCharges: (data['extraCharges'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      finalAmount: (data['finalAmount'] ?? 0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      menuItems: menuItems,
      customItems: (data['customItems'] as List?)
          ?.map((e) => CustomItem.fromMap(e))
          .toList() ?? [],
      status: OrderStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => OrderStatus.pending,
      ),
      menuItemProgress: loadedProgress,
    );
  }

  // Helper methods
  bool get isCompleted => 
    menuItemProgress.isNotEmpty && 
    menuItemProgress.every((mp) => mp.status == MenuItemStatus.prepared);

  int get completedMenuItemsCount => 
    menuItemProgress.where((mp) => mp.status == MenuItemStatus.prepared).length;

  double get completionPercentage => 
    menuItemProgress.isEmpty ? 0 : (completedMenuItemsCount / menuItemProgress.length);

  Order copyWith({
    OrderStatus? status,
    List<MenuItemProgress>? menuItemProgress,
  }) {
    return Order(
      id: id,
      plateTitle: plateTitle,
      functionDate: functionDate,
      venue: venue,
      guestCount: guestCount,
      contactName: contactName,
      contactPhone: contactPhone,
      notes: notes,
      managerName: managerName,
      budget: budget,
      totalAmount: totalAmount,
      extraCharges: extraCharges,
      discount: discount,
      finalAmount: finalAmount,
      createdAt: createdAt,
      menuItems: menuItems,
      customItems: customItems,
      status: status ?? this.status,
      menuItemProgress: menuItemProgress ?? this.menuItemProgress,
    );
  }
}