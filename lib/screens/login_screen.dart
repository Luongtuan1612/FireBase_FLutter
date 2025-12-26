import 'package:flutter/material.dart';
import '../repositories/library_repository.dart';
import '../services/session_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _repo = LibraryRepository();
  final _controller = TextEditingController();
  bool _loading = false;

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _login() async {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      _snack("Nhập email hoặc userId");
      return;
    }

    setState(() => _loading = true);
    try {
      final user = input.contains('@')
          ? await _repo.getUserByEmail(input)
          : await _repo.getUserById(input);

      if (user == null) {
        _snack("Không tìm thấy tài khoản");
        return;
      }

      await SessionService.saveUserId(user.userId);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/books');
    } catch (e) {
      _snack("Lỗi đăng nhập: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: "Email hoặc userId",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const CircularProgressIndicator()
                    : const Text("Đăng nhập"),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/register'),
              child: const Text("Chưa có tài khoản? Đăng ký"),
            ),
          ],
        ),
      ),
    );
  }
}
