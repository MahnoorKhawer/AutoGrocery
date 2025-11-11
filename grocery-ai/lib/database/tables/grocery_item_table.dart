class GroceryItemModel {
  int? id;
  String name;
  String quantity;
  String cost; // User-entered or predicted
  String category; // E.g., dairy, meat, grains
  bool isPurchased;
  bool isPredicted; // AI-based
  bool isSynced;
  String monthKey; // e.g., "2024-07"

  GroceryItemModel({
    this.id,
    required this.name,
    required this.quantity,
    required this.cost,
    required this.category,
    required this.monthKey,
    this.isPurchased = false,
    this.isPredicted = false,
    this.isSynced = false,
  });

  factory GroceryItemModel.fromJson(Map<String, dynamic> json) => GroceryItemModel(
    id: json['id'],
    name: json['name'],
    quantity: json['quantity'],
    cost: json['cost'],
    category: json['category'],
    isPurchased: json['isPurchased'] == 1,
    isPredicted: json['isPredicted'] == 1,
    isSynced: json['isSynced'] == 1,
    monthKey: json['monthKey'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'cost': cost,
    'category': category,
    'isPurchased': isPurchased ? 1 : 0,
    'isPredicted': isPredicted ? 1 : 0,
    'isSynced': isSynced ? 1 : 0,
    'monthKey': monthKey,
  };
}
