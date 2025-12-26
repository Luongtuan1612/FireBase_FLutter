import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String address;
  final Timestamp? createdAt;
  final String role;

  UserModel({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    this.createdAt,
    required this.role,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, {required String docId}) {
    return UserModel(
      userId: docId,
      email: (map['email'] ?? '').toString(),
      fullName: (map['fullName'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      createdAt: map['createdAt'],
      role: (map['role'] ?? 'student').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'address': address,
      'createdAt': createdAt,
      'role': role,
    };
  }
}
