class PendingMonthlyList {
  final String monthKey;
  final DateTime generatedAt;
  final List<PendingGroceryItem> items;
  bool isConfirmed;

  PendingMonthlyList({
    required this.monthKey,
    required this.generatedAt,
    required this.items,
    this.isConfirmed = false,
  });

  factory PendingMonthlyList.fromJson(Map<String, dynamic> json) {
    return PendingMonthlyList(
      monthKey: json['monthKey'],
      generatedAt: DateTime.parse(json['generatedAt']),
      items: (json['items'] as List)
          .map((e) => PendingGroceryItem.fromJson(e))
          .toList(),
      isConfirmed: json['isConfirmed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'monthKey': monthKey,
    'generatedAt': generatedAt.toIso8601String(),
    'items': items.map((e) => e.toJson()).toList(),
    'isConfirmed': isConfirmed,
  };
}

class PendingGroceryItem {
  final String name;
  final String quantity;
  final String cost;
  final String category;
  bool isChecked;

  PendingGroceryItem({
    required this.name,
    required this.quantity,
    required this.cost,
    required this.category,
    this.isChecked = true,
  });

  factory PendingGroceryItem.fromJson(Map<String, dynamic> json) {
    return PendingGroceryItem(
      name: json['name'],
      quantity: json['quantity'],
      cost: json['cost'],
      category: json['category'],
      isChecked: json['isChecked'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'cost': cost,
    'category': category,
    'isChecked': isChecked,
  };
}