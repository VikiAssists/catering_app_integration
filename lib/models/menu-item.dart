

class MenuItem {
  const MenuItem({
    required this.id,
    required this.plates,
    required this.name,
    // required this.imageUrl,
    // required this.ingredients,
    // required this.steps,
    //
    // required this.isGlutenFree,
    // required this.isLactoseFree,
    // required this.isVegan,
    // required this.isVegetarian,
    required this.pricePerPlate,
  });

  final String id;
  final List<String> plates;
  final String name;
  // final String imageUrl;
  // final List<String> ingredients;
  // final List<String> steps;
  //
  // final bool isGlutenFree;
  // final bool isLactoseFree;
  // final bool isVegan;
  // final bool isVegetarian;
  final double pricePerPlate;

  // 🔥 Firestore serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'plates': plates,
      'name': name,
      // 'imageUrl': imageUrl,
      // 'ingredients': ingredients,
      // 'steps': steps,
      //
      // 'isGlutenFree': isGlutenFree,
      // 'isLactoseFree': isLactoseFree,
      // 'isVegan': isVegan,
      // 'isVegetarian': isVegetarian,
      // 'pricePerPlate': pricePerPlate,
    };
  }

  factory MenuItem.fromMap(Map<String, dynamic> map) {
    return MenuItem(
      id: map['id'] ?? '',
      plates: List<String>.from(map['plates'] ?? map['plates'] ?? []),
      name: map['name'] ?? '',
      // imageUrl: map['imageUrl'] ?? '',
      // ingredients: List<String>.from(map['ingredients'] ?? []),
      // steps: List<String>.from(map['steps'] ?? []),
      //
      // isGlutenFree: map['isGlutenFree'] ?? false,
      // isLactoseFree: map['isLactoseFree'] ?? false,
      // isVegan: map['isVegan'] ?? false,
      // isVegetarian: map['isVegetarian'] ?? false,
      pricePerPlate: (map['pricePerPlate'] ?? 0).toDouble(),
    );
  }

  MenuItem copyWith({
    String? id,
    List<String>? plates,
    String? name,
    // String? imageUrl,
    // List<String>? ingredients,
    // List<String>? steps,
    // bool? isGlutenFree,
    // bool? isLactoseFree,
    // bool? isVegan,
    // bool? isVegetarian,
    double? pricePerPlate,
  }) {
    return MenuItem(
      id: id ?? this.id,
      plates: plates ?? this.plates,
      name: name ?? this.name,
      // imageUrl: imageUrl ?? this.imageUrl,
      // ingredients: ingredients ?? this.ingredients,
      // steps: steps ?? this.steps,
      // isGlutenFree: isGlutenFree ?? this.isGlutenFree,
      // isLactoseFree: isLactoseFree ?? this.isLactoseFree,
      // isVegan: isVegan ?? this.isVegan,
      // isVegetarian: isVegetarian ?? this.isVegetarian,
      pricePerPlate: pricePerPlate ?? this.pricePerPlate,
    );
  }
}
