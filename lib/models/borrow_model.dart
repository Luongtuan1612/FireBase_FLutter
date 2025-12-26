import 'package:cloud_firestore/cloud_firestore.dart';

class BorrowModel {
  final String borrowId;
  final String userId;
  final String bookId;
  final Timestamp borrowDate;
  final Timestamp dueDate;
  final Timestamp? returnDate;
  final String status; // borrowed/returned/overdue
  final String? notes;

  BorrowModel({
    required this.borrowId,
    required this.userId,
    required this.bookId,
    required this.borrowDate,
    required this.dueDate,
    this.returnDate,
    required this.status,
    this.notes,
  });

  factory BorrowModel.fromMap(Map<String, dynamic> map, {required String docId}) {
    return BorrowModel(
      borrowId: docId,
      userId: (map['userId'] ?? '').toString(),
      bookId: (map['bookId'] ?? '').toString(),
      borrowDate: map['borrowDate'] as Timestamp,
      dueDate: map['dueDate'] as Timestamp,
      returnDate: map['returnDate'],
      status: (map['status'] ?? 'borrowed').toString(),
      notes: map['notes'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'bookId': bookId,
      'borrowDate': borrowDate,
      'dueDate': dueDate,
      'returnDate': returnDate,
      'status': status,
      'notes': notes,
    };
  }
}
