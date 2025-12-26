import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/book_model.dart';
import '../models/borrow_model.dart';
import '../repositories/library_repository.dart';
import '../services/session_service.dart';

class BookDetailScreen extends StatefulWidget {
  final String bookId;
  const BookDetailScreen({super.key, required this.bookId});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _repo = LibraryRepository();
  final _df = DateFormat('yyyy-MM-dd HH:mm');
  bool _loadingBorrow = false;

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showBorrowDialog(BookModel book) async {
    int days = 7;

    final result = await showDialog<int>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Mượn sách"),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Chọn số ngày mượn (1 - 30)"),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: days.toDouble(),
                          min: 1,
                          max: 30,
                          divisions: 29,
                          label: "$days",
                          onChanged: (v) => setLocal(() => days = v.round()),
                        ),
                      ),
                      SizedBox(width: 48, child: Text("$days")),
                    ],
                  )
                ],
              );
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
            ElevatedButton(onPressed: () => Navigator.pop(context, days), child: const Text("Mượn")),
          ],
        );
      },
    );

    if (result == null) return;

    setState(() => _loadingBorrow = true);
    try {
      final userId = await SessionService.getUserId();
      if (userId == null) {
        _snack("Bạn chưa đăng nhập");
        return;
      }
      await _repo.borrowBook(userId, book.bookId, result);
      _snack("Mượn thành công ($result ngày)");
    } catch (e) {
      final msg = e.toString();
      if (msg.contains("Out of stock")) _snack("Hết sách");
      else if (msg.contains("borrowed 5")) _snack("Bạn đã mượn quá 5 sách");
      else _snack("Lỗi: $e");
    } finally {
      if (mounted) setState(() => _loadingBorrow = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookId = widget.bookId;

    return Scaffold(
      appBar: AppBar(title: const Text("Book Detail")),
      body: FutureBuilder<BookModel?>(
        future: _repo.getBookById(bookId),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text("Error: ${snap.error}"));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final book = snap.data;
          if (book == null) return const Center(child: Text("Book not found"));

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text("Author: ${book.author}"),
                Text("ISBN: ${book.isbn}"),
                Text("Category: ${book.category}"),
                Text("Publisher: ${book.publisher} (${book.publishedYear})"),
                const SizedBox(height: 8),
                Text("Total: ${book.totalCopies} • Available: ${book.availableCopies}"),
                const SizedBox(height: 10),
                const Text("Description:", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(book.description.isEmpty ? "(no description)" : book.description),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: (_loadingBorrow || book.availableCopies <= 0)
                        ? null
                        : () => _showBorrowDialog(book),
                    child: _loadingBorrow
                        ? const CircularProgressIndicator()
                        : Text(book.availableCopies <= 0 ? "Hết sách" : "Mượn sách"),
                  ),
                ),
                const SizedBox(height: 12),
                const Text("Borrow history:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Expanded(
                  child: StreamBuilder<List<BorrowModel>>(
                    stream: _repo.watchBorrowsByBook(book.bookId),
                    builder: (context, bSnap) {
                      if (bSnap.hasError) return Text("Error: ${bSnap.error}");
                      if (!bSnap.hasData) return const Center(child: CircularProgressIndicator());

                      final borrows = bSnap.data!;
                      if (borrows.isEmpty) {
                        return const Text("No borrows yet");
                      }

                      return ListView.separated(
                        itemCount: borrows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final br = borrows[i];
                          final borrowDate = _df.format(br.borrowDate.toDate());
                          final dueDate = _df.format(br.dueDate.toDate());
                          final returned = br.returnDate != null
                              ? _df.format(br.returnDate!.toDate())
                              : "-";

                          // overdue highlight
                          final now = DateTime.now();
                          final isOver = br.status != 'returned' && br.dueDate.toDate().isBefore(now);

                          return ListTile(
                            title: Text("User: ${br.userId} • Status: ${isOver ? 'overdue' : br.status}"),
                            subtitle: Text(
                              "Borrow: $borrowDate\nDue: $dueDate\nReturn: $returned",
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
