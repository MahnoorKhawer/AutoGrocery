class WishlistModel {
  int? id;
  String name;
  String cost;
  bool isFulfilled;
  String? fulfilledDate; // ✅ NEW: Track when item was fulfilled
  String? monthKey; // ✅ NEW: Track which month it was fulfilled in

  WishlistModel({
    this.id,
    required this.name,
    required this.cost,
    this.isFulfilled = false,
    this.fulfilledDate, // NEW
    this.monthKey, // NEW
  });

  factory WishlistModel.fromJson(Map<String, dynamic> json) => WishlistModel(
    id: json['id'],
    name: json['name'],
    cost: json['cost'],
    isFulfilled: json['isFulfilled'] == 1,
    fulfilledDate: json['fulfilledDate'], // NEW
    monthKey: json['monthKey'], // NEW
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cost': cost,
    'isFulfilled': isFulfilled ? 1 : 0,
    'fulfilledDate': fulfilledDate, // NEW
    'monthKey': monthKey, // NEW
  };
}