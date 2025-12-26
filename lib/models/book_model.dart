import 'package:cloud_firestore/cloud_firestore.dart';

class BookModel {
  final String bookId;
  final String title;
  final String author;
  final String isbn;
  final String category;
  final String description;
  final int totalCopies;
  final int availableCopies;
  final int publishedYear;
  final String publisher;
  final Timestamp? createdAt;

  BookModel({
    required this.bookId,
    required this.title,
    required this.author,
    required this.isbn,
    required this.category,
    required this.description,
    required this.totalCopies,
    required this.availableCopies,
    required this.publishedYear,
    required this.publisher,
    this.createdAt,
  });

  factory BookModel.fromMap(Map<String, dynamic> map, {required String docId}) {
    return BookModel(
      bookId: docId,
      title: (map['title'] ?? '').toString(),
      author: (map['author'] ?? '').toString(),
      isbn: (map['isbn'] ?? '').toString(),
      category: (map['category'] ?? 'Novel').toString(),
      description: (map['description'] ?? '').toString(),
      totalCopies: (map['totalCopies'] ?? 0) as int,
      availableCopies: (map['availableCopies'] ?? 0) as int,
      publishedYear: (map['publishedYear'] ?? 0) as int,
      publisher: (map['publisher'] ?? '').toString(),
      createdAt: map['createdAt'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'author': author,
      'isbn': isbn,
      'category': category,
      'description': description,
      'totalCopies': totalCopies,
      'availableCopies': availableCopies,
      'publishedYear': publishedYear,
      'publisher': publisher,
      'createdAt': createdAt,
    };
  }
}
