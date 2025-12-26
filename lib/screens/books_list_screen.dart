import 'package:flutter/material.dart';

import '../models/book_model.dart';
import '../repositories/library_repository.dart';
import '../services/session_service.dart';

class BooksListScreen extends StatefulWidget {
  const BooksListScreen({super.key});

  @override
  State<BooksListScreen> createState() => _BooksListScreenState();
}

class _BooksListScreenState extends State<BooksListScreen> {
  final _repo = LibraryRepository();
  final _searchCtrl = TextEditingController();

  String _category = 'All';

  static const categories = ['All', 'Novel', 'Science', 'History', 'Technology'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BookModel> _applyFilter(List<BookModel> books) {
    final keyword = _searchCtrl.text.trim().toLowerCase();
    return books.where((b) {
      final okCat = (_category == 'All') || (b.category == _category);
      final okKey = keyword.isEmpty ||
          b.title.toLowerCase().contains(keyword) ||
          b.author.toLowerCase().contains(keyword) ||
          b.isbn.toLowerCase().contains(keyword);
      return okCat && okKey;
    }).toList();
  }

  Future<void> _logout() async {
    await SessionService.clear();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Books"),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/my-borrows'),
            icon: const Icon(Icons.library_books),
            tooltip: "My borrows",
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                labelText: "Search (title/author/isbn)",
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _category,
              items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v ?? 'All'),
              decoration: const InputDecoration(
                labelText: "Category",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<List<BookModel>>(
                stream: _repo.watchAllBooks(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(child: Text("Error: ${snap.error}"));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final filtered = _applyFilter(snap.data!);
                  if (filtered.isEmpty) {
                    return const Center(child: Text("No books found"));
                  }

                  return ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final b = filtered[i];
                      final stock = b.availableCopies;
                      return ListTile(
                        title: Text(b.title),
                        subtitle: Text("${b.author} • ${b.category} • ISBN: ${b.isbn}"),
                        trailing: Text(
                          "Available: $stock",
                          style: TextStyle(color: stock > 0 ? Colors.green : Colors.red),
                        ),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/book-detail',
                          arguments: {'bookId': b.bookId},
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
