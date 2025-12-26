import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/borrow_model.dart';
import '../repositories/library_repository.dart';
import '../services/session_service.dart';

class MyBorrowsScreen extends StatefulWidget {
  const MyBorrowsScreen({super.key});

  @override
  State<MyBorrowsScreen> createState() => _MyBorrowsScreenState();
}

class _MyBorrowsScreenState extends State<MyBorrowsScreen> {
  final _repo = LibraryRepository();
  final _df = DateFormat('yyyy-MM-dd HH:mm');

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _returnBook(String borrowId) async {
    try {
      await _repo.returnBook(borrowId);
      _snack("Trả sách thành công");
    } catch (e) {
      _snack("Lỗi trả sách: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Borrows")),
      body: FutureBuilder<String?>(
        future: SessionService.getUserId(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final userId = snap.data;
          if (userId == null) return const Center(child: Text("Not logged in"));

          return StreamBuilder<List<BorrowModel>>(
            stream: _repo.watchBorrowsByUser(userId),
            builder: (context, bSnap) {
              if (bSnap.hasError) return Center(child: Text("Error: ${bSnap.error}"));
              if (!bSnap.hasData) return const Center(child: CircularProgressIndicator());

              final borrows = bSnap.data!;
              final active = borrows.where((b) => b.status != 'returned').toList();
              final returned = borrows.where((b) => b.status == 'returned').toList();

              return DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    const TabBar(
                      tabs: [
                        Tab(text: "Active"),
                        Tab(text: "Returned"),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildList(active, activeMode: true),
                          _buildList(returned, activeMode: false),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildList(List<BorrowModel> list, {required bool activeMode}) {
    if (list.isEmpty) {
      return Center(child: Text(activeMode ? "No active borrows" : "No returned borrows"));
    }

    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final br = list[i];
        final borrowDate = _df.format(br.borrowDate.toDate());
        final dueDate = _df.format(br.dueDate.toDate());
        final returnDate = br.returnDate != null ? _df.format(br.returnDate!.toDate()) : "-";

        final isOver = activeMode && br.dueDate.toDate().isBefore(DateTime.now());

        return ListTile(
          title: Text("Book: ${br.bookId} • ${isOver ? 'overdue' : br.status}"),
          subtitle: Text("Borrow: $borrowDate\nDue: $dueDate\nReturn: $returnDate"),
          trailing: activeMode
              ? ElevatedButton(
                  onPressed: () => _returnBook(br.borrowId),
                  child: const Text("Trả"),
                )
              : null,
        );
      },
    );
  }
}
