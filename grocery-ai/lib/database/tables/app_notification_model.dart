class AppNotificationModel {
  int? id;
  String title;
  String message;
  String type; // 'monthly_list', 'reminder', etc.
  String monthKey;
  bool isRead;
  DateTime createdAt;

  AppNotificationModel({
    this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.monthKey,
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) => AppNotificationModel(
    id: json['id'],
    title: json['title'],
    message: json['message'],
    type: json['type'],
    monthKey: json['monthKey'],
    isRead: json['isRead'] == 1,
    createdAt: DateTime.parse(json['createdAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'type': type,
    'monthKey': monthKey,
    'isRead': isRead ? 1 : 0,
    'createdAt': createdAt.toIso8601String(),
  };
}

class ListGenerationStatus {
  String monthKey;
  bool isGenerated;
  bool isConfirmed;
  DateTime? generatedAt;
  DateTime? confirmedAt;

  ListGenerationStatus({
    required this.monthKey,
    this.isGenerated = false,
    this.isConfirmed = false,
    this.generatedAt,
    this.confirmedAt,
  });

  factory ListGenerationStatus.fromJson(Map<String, dynamic> json) => ListGenerationStatus(
    monthKey: json['monthKey'],
    isGenerated: json['isGenerated'] == 1,
    isConfirmed: json['isConfirmed'] == 1,
    generatedAt: json['generatedAt'] != null ? DateTime.parse(json['generatedAt']) : null,
    confirmedAt: json['confirmedAt'] != null ? DateTime.parse(json['confirmedAt']) : null,
  );

  Map<String, dynamic> toJson() => {
    'monthKey': monthKey,
    'isGenerated': isGenerated ? 1 : 0,
    'isConfirmed': isConfirmed ? 1 : 0,
    'generatedAt': generatedAt?.toIso8601String(),
    'confirmedAt': confirmedAt?.toIso8601String(),
  };
}