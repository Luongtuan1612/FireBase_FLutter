import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/book_model.dart';
import '../models/borrow_model.dart';
import '../models/user_model.dart';

class LibraryRepository {
  // FirebaseFirestore instance để thao tác với Firestore
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 3 collection chính theo cấu trúc đề: users, books, borrows
  // Dùng generic Map<String, dynamic> để d.data() trả về đúng kiểu Map
  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _books => _db.collection('books');
  CollectionReference<Map<String, dynamic>> get _borrows => _db.collection('borrows');

  // =========================
  // USER (users collection)
  // =========================

  /// Thêm user mới vào Firestore
  /// docId = user.userId (bạn tự tạo userId)
  Future<void> addUser(UserModel user) async {
    await _users.doc(user.userId).set({
      ...user.toMap(), // "..." để rải các field trong user.toMap() ra ngoài
      'createdAt': FieldValue.serverTimestamp(), // server tạo timestamp chuẩn
    });
  }

  /// Lấy user theo userId
  Future<UserModel?> getUserById(String userId) async {
    final doc = await _users.doc(userId).get();
    if (!doc.exists) return null;

    // doc.data()! vì chắc chắn tồn tại mới vào đây
    return UserModel.fromMap(doc.data()!, docId: doc.id);
  }

  /// Lấy user theo email (login bằng email)
  /// limit(1) vì email chỉ nên có 1 account
  Future<UserModel?> getUserByEmail(String email) async {
    final snap = await _users.where('email', isEqualTo: email).limit(1).get();
    if (snap.docs.isEmpty) return null;

    final d = snap.docs.first;
    return UserModel.fromMap(d.data(), docId: d.id);
  }

  /// Lấy toàn bộ users (sắp xếp theo createdAt giảm dần)
  Future<List<UserModel>> getAllUsers() async {
    final snap = await _users.orderBy('createdAt', descending: true).get();
    return snap.docs.map((d) => UserModel.fromMap(d.data(), docId: d.id)).toList();
  }

  /// Update user theo Map updates (chỉ update những field truyền vào)
  Future<void> updateUser(String userId, Map<String, dynamic> updates) async {
    await _users.doc(userId).update(updates);
  }

  /// Xoá user, nhưng CHẶN nếu user đang có sách mượn chưa trả
  ///
  /// Lưu ý: Ở đây "lọc ở client" để né lỗi Firestore index:
  /// - Không dùng: where('status', isNotEqualTo: 'returned')
  /// - Chỉ query theo userId rồi tự lọc trong Dart
  Future<void> deleteUser(String userId) async {
    // Lấy tất cả borrow của user
    final snap = await _borrows.where('userId', isEqualTo: userId).get();

    // any(): chỉ cần 1 borrow status != returned là coi như đang mượn
    final hasActive = snap.docs.any((d) {
      final data = d.data();
      final status = (data['status'] ?? 'borrowed').toString();
      return status != 'returned';
    });

    if (hasActive) {
      throw Exception("Cannot delete user with active borrows");
    }

    // Không có active borrows -> xoá user
    await _users.doc(userId).delete();
  }

  // =========================
  // BOOK (books collection)
  // =========================

  /// Thêm book mới
  /// - availableCopies = totalCopies (mới tạo thì còn đủ)
  Future<void> addBook(BookModel book) async {
    await _books.doc(book.bookId).set({
      ...book.toMap(),
      'availableCopies': book.totalCopies,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Lấy book theo bookId
  Future<BookModel?> getBookById(String bookId) async {
    final doc = await _books.doc(bookId).get();
    if (!doc.exists) return null;
    return BookModel.fromMap(doc.data()!, docId: doc.id);
  }

  /// Realtime danh sách sách (Stream)
  /// orderBy('title') là 1-field orderBy nên thường không đòi composite index
  Stream<List<BookModel>> watchAllBooks() {
    return _books.orderBy('title').snapshots().map((snap) {
      return snap.docs.map((d) => BookModel.fromMap(d.data(), docId: d.id)).toList();
    });
  }

  /// Lấy toàn bộ books (Future)
  Future<List<BookModel>> getAllBooks() async {
    final snap = await _books.orderBy('title').get();
    return snap.docs.map((d) => BookModel.fromMap(d.data(), docId: d.id)).toList();
  }

  /// Search sách "ở client" (không search Firestore)
  /// - Lấy all books rồi filter contains keyword (case-insensitive)
  Future<List<BookModel>> searchBooks(String keyword) async {
    final k = keyword.trim().toLowerCase();
    if (k.isEmpty) return await getAllBooks();

    final all = await getAllBooks();
    return all.where((b) {
      final title = b.title.toLowerCase();
      final author = b.author.toLowerCase();
      final isbn = b.isbn.toLowerCase();
      return title.contains(k) || author.contains(k) || isbn.contains(k);
    }).toList();
  }

  /// Lấy sách theo category
  /// - Chỉ where(category==...) rồi sort client theo title
  /// -> né trường hợp where + orderBy gây yêu cầu composite index
  Future<List<BookModel>> getBooksByCategory(String category) async {
    final snap = await _books.where('category', isEqualTo: category).get();

    final list = snap.docs.map((d) => BookModel.fromMap(d.data(), docId: d.id)).toList();

    // sort title tăng dần (A-Z)
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  /// Update book theo Map updates
  Future<void> updateBook(String bookId, Map<String, dynamic> updates) async {
    await _books.doc(bookId).update(updates);
  }

  // =========================
  // BORROW (borrows collection)
  // =========================

  /// Mượn sách:
  /// - Validate daysToBorrow 1..30
  /// - Transaction để đảm bảo:
  ///   1) check availableCopies > 0
  ///   2) check user đang mượn < 5 (lọc client)
  ///   3) tạo borrow doc
  ///   4) giảm availableCopies
  Future<void> borrowBook(String userId, String bookId, int daysToBorrow) async {
    if (daysToBorrow < 1 || daysToBorrow > 30) {
      throw Exception("daysToBorrow must be 1..30");
    }

    final bookRef = _books.doc(bookId);
    final borrowsRef = _borrows;

    await _db.runTransaction((tx) async {
      // (1) Lấy book
      final bookSnap = await tx.get(bookRef);
      if (!bookSnap.exists) throw Exception("Book not found");

      final bookData = bookSnap.data()!;
      final available = (bookData['availableCopies'] ?? 0) as int;
      if (available <= 0) throw Exception("Out of stock");

      // (2) Check active borrows <= 5
      // Lưu ý: query này KHÔNG dùng isNotEqualTo để né index
      final snap = await borrowsRef.where('userId', isEqualTo: userId).get();

      // đếm số borrow có status != returned
      final activeCount = snap.docs.where((d) {
        final data = d.data();
        final status = (data['status'] ?? 'borrowed').toString();
        return status != 'returned';
      }).length;

      if (activeCount >= 5) {
        throw Exception("User has borrowed 5 books already");
      }

      // (3) Tạo borrow doc mới
      final now = Timestamp.now();
      final due = Timestamp.fromDate(DateTime.now().add(Duration(days: daysToBorrow)));

      final newBorrow = borrowsRef.doc(); // auto-id
      tx.set(newBorrow, {
        'userId': userId,
        'bookId': bookId,
        'borrowDate': now,
        'dueDate': due,
        'returnDate': null, // chưa trả
        'status': 'borrowed',
        'notes': null,
      });

      // (4) Giảm availableCopies
      tx.update(bookRef, {'availableCopies': available - 1});
    });
  }

  /// Trả sách:
  /// - Transaction:
  ///   1) lấy borrow
  ///   2) nếu đã returned thì thôi
  ///   3) lấy book -> tăng availableCopies
  ///   4) update borrow: returnDate + status = returned
  Future<void> returnBook(String borrowId) async {
    final borrowRef = _borrows.doc(borrowId);

    await _db.runTransaction((tx) async {
      final borrowSnap = await tx.get(borrowRef);
      if (!borrowSnap.exists) throw Exception("Borrow not found");

      final borrowData = borrowSnap.data()!;
      final status = (borrowData['status'] ?? 'borrowed').toString();
      if (status == 'returned') return;

      final bookId = (borrowData['bookId'] ?? '').toString();
      if (bookId.isEmpty) throw Exception("Invalid borrow data: bookId");

      final bookRef = _books.doc(bookId);

      final bookSnap = await tx.get(bookRef);
      if (!bookSnap.exists) throw Exception("Book not found");

      final bookData = bookSnap.data()!;
      final available = (bookData['availableCopies'] ?? 0) as int;

      // update borrow
      tx.update(borrowRef, {
        'returnDate': Timestamp.now(),
        'status': 'returned',
      });

      // tăng availableCopies
      tx.update(bookRef, {'availableCopies': available + 1});
    });
  }

  /// Realtime borrows theo userId:
  /// - Chỉ where(userId==...) rồi sort client theo borrowDate desc
  /// -> né index (không where + orderBy)
  Stream<List<BorrowModel>> watchBorrowsByUser(String userId) {
    return _borrows.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => BorrowModel.fromMap(d.data(), docId: d.id))
          .toList();

      // sort borrowDate giảm dần (mới nhất lên đầu)
      list.sort((a, b) => b.borrowDate.compareTo(a.borrowDate));
      return list;
    });
  }

  /// Realtime borrows theo bookId (lịch sử mượn của 1 cuốn)
  /// - sort client tương tự
  Stream<List<BorrowModel>> watchBorrowsByBook(String bookId) {
    return _borrows.where('bookId', isEqualTo: bookId).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => BorrowModel.fromMap(d.data(), docId: d.id))
          .toList();

      list.sort((a, b) => b.borrowDate.compareTo(a.borrowDate));
      return list;
    });
  }

  /// Lấy borrows theo userId (Future) - sort client
  Future<List<BorrowModel>> getBorrowsByUser(String userId) async {
    final snap = await _borrows.where('userId', isEqualTo: userId).get();

    final list =
        snap.docs.map((d) => BorrowModel.fromMap(d.data(), docId: d.id)).toList();

    list.sort((a, b) => b.borrowDate.compareTo(a.borrowDate));
    return list;
  }

  /// Lấy borrows theo bookId (Future) - sort client
  Future<List<BorrowModel>> getBorrowsByBook(String bookId) async {
    final snap = await _borrows.where('bookId', isEqualTo: bookId).get();

    final list =
        snap.docs.map((d) => BorrowModel.fromMap(d.data(), docId: d.id)).toList();

    list.sort((a, b) => b.borrowDate.compareTo(a.borrowDate));
    return list;
  }

  /// Lấy tất cả borrows còn đang mượn (status != returned)
  /// - Lấy hết rồi lọc client
  Future<List<BorrowModel>> getActiveBorrows() async {
    final snap = await _borrows.get();

    final list =
        snap.docs.map((d) => BorrowModel.fromMap(d.data(), docId: d.id)).toList();

    return list.where((b) => b.status != 'returned').toList();
  }
}
