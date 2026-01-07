import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:catering_app/models/menu-item.dart';
import 'package:catering_app/data/plates_repository.dart';

class MenuItemsRepository {
  MenuItemsRepository._();
  static final instance = MenuItemsRepository._();

  final _db = FirebaseFirestore.instance;
  final _collection = 'meals';

  /// Add new menu Item
  Future<void> addMenuItem(MenuItem menuItem) async {
    await _db.collection(_collection).doc(menuItem.id).set(menuItem.toMap());
    // Sync with plates
    for (final plateId in menuItem.plates) {
      try {
        await PlatesRepository.instance.addMenuItemToPlate(plateId, menuItem.id);
      } catch (e) {
        print('Sync error (add item to plate $plateId during add): $e');
      }
    }
  }

  /// Get all items
  Future<List<MenuItem>> getAllMenuItems() async {
    final snapshot = await _db.collection(_collection).get();
    return snapshot.docs.map((doc) => MenuItem.fromMap(doc.data())).toList();
  }

  /// Watch all items (real-time)
  Stream<List<MenuItem>> watchMenuItems() {
    return _db.collection(_collection).snapshots().map(
      (snapshot) => snapshot.docs.map((doc) => MenuItem.fromMap(doc.data())).toList(),
    );
  }

  /// Get items by plate
  Future<List<MenuItem>> getMenuItemsByPlate(String plateId) async {
    final snapshot = await _db
        .collection(_collection)
        .where('plates', arrayContains: plateId)
        .get();
    return snapshot.docs.map((doc) => MenuItem.fromMap(doc.data())).toList();
  }

  /// Update item
  Future<void> updateMenuItem(MenuItem menuItem) async {
    // Get old item to find which plates were removed
    final oldDoc = await _db.collection(_collection).doc(menuItem.id).get();
    if (oldDoc.exists) {
      final oldMenuItem = MenuItem.fromMap(oldDoc.data()!);
      // Remove from plates that are no longer selected
      for (final oldPlateId in oldMenuItem.plates) {
        if (!menuItem.plates.contains(oldPlateId)) {
          try {
            await PlatesRepository.instance.removeMenuItemFromPlate(oldPlateId, menuItem.id);
          } catch (e) {
            print('Sync error (remove item from plate $oldPlateId): $e');
            // Ignore [not-found] errors for legacy plates
          }
        }
      }
    }

    await _db.collection(_collection).doc(menuItem.id).set(menuItem.toMap(), SetOptions(merge: true));

    // Add to newly selected plates
    for (final plateId in menuItem.plates) {
      try {
        await PlatesRepository.instance.addMenuItemToPlate(plateId, menuItem.id);
      } catch (e) {
        print('Sync error (add item to plate $plateId): $e');
        // Ignore [not-found] errors for legacy plates
      }
    }
  }

  /// Delete item
  Future<void> deleteMenuItem(String menuItemId) async {
    final doc = await _db.collection(_collection).doc(menuItemId).get();
    if (doc.exists) {
      final menuItem = MenuItem.fromMap(doc.data()!);
      // Remove from all plates
      for (final plateId in menuItem.plates) {
        try {
          await PlatesRepository.instance.removeMenuItemFromPlate(plateId, menuItemId);
        } catch (e) {
          print('Sync error (remove menuItem from plate $plateId during delete): $e');
        }
      }
    }
    await _db.collection(_collection).doc(menuItemId).delete();
  }

  /// Search menu items by name
  Future<List<MenuItem>> searchMenuItems(String query) async {
    final snapshot = await _db.collection(_collection).get();
    final menuItems = snapshot.docs.map((doc) => MenuItem.fromMap(doc.data())).toList();
    
    return menuItems.where((menuItem) => 
      menuItem.name.toLowerCase().contains(query.toLowerCase())
    ).toList();
  }

  /// Specialized method for toggling a plate in a menu item without full sync
  Future<void> togglePlateInMenuItem(String menuItemId, String plateId, bool isAdding) async {
    final batch = _db.batch();
    
    // Update MenuItem document
    final menuItemRef = _db.collection(_collection).doc(menuItemId);
    batch.update(menuItemRef, {
      'plates': isAdding 
          ? FieldValue.arrayUnion([plateId]) 
          : FieldValue.arrayRemove([plateId]),
    });

    // Update Plate document
    final plateRef = _db.collection('plates').doc(plateId);
    batch.update(plateRef, {
      'menuItemIds': isAdding 
          ? FieldValue.arrayUnion([menuItemId]) 
          : FieldValue.arrayRemove([menuItemId]),
    });

    await batch.commit();
  }
}