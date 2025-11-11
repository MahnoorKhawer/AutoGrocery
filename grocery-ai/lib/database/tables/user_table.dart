import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserTable {
  int? uId;
  String? name;
  String? email;
  String? fcmToken;
  String? gender;
  String? profileImage;
  String? phoneNumber;
  String? income;

  UserTable({
    this.uId,
    this.name,
    this.email,
    this.fcmToken,
    this.gender,

    this.profileImage,
    this.phoneNumber,
    this.income,
  });

  factory UserTable.fromRawJson(String str) =>
      UserTable.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  factory UserTable.fromJson(Map<String, dynamic> json) => UserTable(
    uId: json["uId"],
    name: json["name"],
    email: json["email"],
    fcmToken: json["fcmToken"],
    gender: json["gender"],
    profileImage: json["profileImage"],
    phoneNumber: json["phoneNumber"],
    income: json["income"],
  );

  Map<String, dynamic> toJson() => {
    "uId": uId,
    "name": name,
    "email": email,
    "fcmToken": fcmToken,
    "gender": gender,
    "profileImage": profileImage,
    "phoneNumber": phoneNumber,
    "income": income,
  };

  fromDocumentSnapshot(DocumentSnapshot<Object?> doc) {
    final data = doc.data() as Map<String, dynamic>;
    UserTable user = UserTable.fromJson(data);
    return user;
  }
}
