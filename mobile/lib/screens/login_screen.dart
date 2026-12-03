import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final app = context.read<AppState>();
    final ok = await runBusy(context, () => app.login(_email.text.trim(), _pass.text));
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Masuk')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const Icon(Icons.mosque, size: 72, color: kHijau),
          const SizedBox(height: 8),
          const Text('Masuk ke akun wakif atau pengelola', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: deco('Email', prefix: const Icon(Icons.email_outlined)),
            validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pass,
            obscureText: _hide,
            decoration: deco('Password', prefix: const Icon(Icons.lock_outline)).copyWith(
              suffixIcon: IconButton(
                icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
            onFieldSubmitted: (_) => _login(),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _login,
            child: const Text('Masuk'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () async {
              final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
              if (ok == true && context.mounted) Navigator.pop(context, true);
            },
            child: const Text('Belum punya akun? Daftar sebagai wakif'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lupa password? Hubungi pengelola wakaf untuk mengatur ulang password Anda.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ]),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _alamat = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _alamat, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_form.currentState!.validate()) return;
    final app = context.read<AppState>();
    final ok = await runBusy(
      context,
      () => app.register({
        'nama': _nama.text.trim(),
        'email': _email.text.trim(),
        'no_hp': _hp.text.trim(),
        'alamat': _alamat.text.trim(),
        'password': _pass.text,
      }),
      sukses: 'Pendaftaran berhasil. Selamat datang!',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun Wakif')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          TextFormField(
            controller: _nama,
            decoration: deco('Nama lengkap', prefix: const Icon(Icons.person_outline)),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: deco('Email', prefix: const Icon(Icons.email_outlined)),
            validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _hp,
            keyboardType: TextInputType.phone,
            decoration: deco('No. HP / WhatsApp', prefix: const Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _alamat,
            decoration: deco('Alamat (opsional)', prefix: const Icon(Icons.home_outlined)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pass,
            obscureText: true,
            decoration: deco('Password (min. 6 karakter)', prefix: const Icon(Icons.lock_outline)),
            validator: (v) => (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pass2,
            obscureText: true,
            decoration: deco('Ulangi password', prefix: const Icon(Icons.lock_outline)),
            validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _daftar,
            child: const Text('Daftar'),
          ),
        ]),
      ),
    );
  }
}
