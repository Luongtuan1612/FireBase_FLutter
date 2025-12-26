import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositories/library_repository.dart';
import '../services/session_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _repo = LibraryRepository();

  final _email = TextEditingController();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  String _role = 'student';
  bool _loading = false;

  final _emailReg = RegExp(r'^[^@]+@[^@]+\.[^@]+');
  final _phoneReg = RegExp(r'^\d{9,11}$');

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _register() async {
    final email = _email.text.trim();
    final name = _fullName.text.trim();
    final phone = _phone.text.trim();
    final address = _address.text.trim();

    if (!_emailReg.hasMatch(email)) return _snack("Email không hợp lệ");
    if (name.isEmpty) return _snack("Nhập họ tên");
    if (!_phoneReg.hasMatch(phone)) return _snack("SĐT không hợp lệ (9-11 số)");
    if (address.isEmpty) return _snack("Nhập địa chỉ");

    setState(() => _loading = true);
    try {
      // check email exists
      final existed = await _repo.getUserByEmail(email);
      if (existed != null) {
        _snack("Email đã tồn tại");
        return;
      }

      final userId = DateTime.now().millisecondsSinceEpoch.toString();

      final user = UserModel(
        userId: userId,
        email: email,
        fullName: name,
        phoneNumber: phone,
        address: address,
        role: _role,
      );

      await _repo.addUser(user);
      await SessionService.saveUserId(userId);

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/books', (r) => false);
    } catch (e) {
      _snack("Lỗi đăng ký: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _fullName.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _fullName,
              decoration: const InputDecoration(labelText: "Họ tên", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "SĐT", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              decoration: const InputDecoration(labelText: "Địa chỉ", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _role,
              items: const [
                DropdownMenuItem(value: 'student', child: Text('student')),
                DropdownMenuItem(value: 'teacher', child: Text('teacher')),
                DropdownMenuItem(value: 'admin', child: Text('admin')),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'student'),
              decoration: const InputDecoration(labelText: "Role", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _register,
                child: _loading ? const CircularProgressIndicator() : const Text("Đăng ký"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
