import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/books_list_screen.dart';
import 'screens/book_detail_screen.dart';
import 'screens/my_borrows_screen.dart';
import 'services/session_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      // Dùng home + FutureBuilder để tránh lỗi route "/" trên web
      // và chọn màn hình theo session userId.
      home: FutureBuilder<String?>(
        future: SessionService.getUserId(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final userId = snap.data;
          return (userId == null)
              ? const LoginScreen()
              : const BooksListScreen();
        },
      ),

      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/books': (_) => const BooksListScreen(),
        '/my-borrows': (_) => const MyBorrowsScreen(),
      },

      onGenerateRoute: (settings) {
        if (settings.name == '/book-detail') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (_) => BookDetailScreen(bookId: args['bookId'] as String),
          );
        }
        return null;
      },
    );
  }
}
