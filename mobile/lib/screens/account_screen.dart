import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'admin/admin_home_screen.dart';
import 'assets_screen.dart';
import 'login_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final u = app.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: ListView(children: [
        if (u == null)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Icon(Icons.account_circle_outlined, size: 80, color: kHijau),
              const SizedBox(height: 8),
              const Text('Masuk untuk menyimpan riwayat dan sertifikat wakaf Anda.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Masuk'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text('Daftar Akun Baru'),
              ),
            ]),
          )
        else ...[
          Card(
            margin: const EdgeInsets.all(16),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: kHijau,
                child: Text(u.nama.isNotEmpty ? u.nama[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 22)),
              ),
              title: Text(u.nama, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${u.email}\n${u.isAdmin ? 'Admin / Nazhir' : 'Wakif'}'),
              isThreeLine: true,
            ),
          ),
          if (u.isAdmin)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              color: kHijau,
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: Colors.white),
                title: const Text('Panel Admin / Nazhir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Verifikasi wakaf, program, aset, laporan', style: TextStyle(color: Colors.white70)),
                trailing: const Icon(Icons.chevron_right, color: Colors.white),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminHomeScreen())),
              ),
            ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Ubah Profil'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.lock_reset),
            title: const Text('Ganti Password'),
            onTap: () => _gantiPassword(context),
          ),
        ],
        const Divider(),
        ListTile(
          leading: const Icon(Icons.inventory_2_outlined),
          title: const Text('Aset Wakaf'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssetsScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Tentang Lembaga'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
        ),
        if (u != null)
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Keluar', style: TextStyle(color: Colors.red)),
            onTap: () async {
              if (await confirm(context, 'Keluar', 'Keluar dari akun ini?', ok: 'Keluar', danger: true)) {
                await app.logout();
              }
            },
          ),
        const SizedBox(height: 24),
        const Center(child: Text('Versi 1.0.0', style: TextStyle(color: Colors.black38, fontSize: 12))),
        const SizedBox(height: 24),
      ]),
    );
  }

  Future<void> _gantiPassword(BuildContext context) async {
    final lama = TextEditingController();
    final baru = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ganti Password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: lama, obscureText: true, decoration: deco('Password lama')),
          const SizedBox(height: 10),
          TextField(controller: baru, obscureText: true, decoration: deco('Password baru (min. 6)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runBusy(
        context,
        () => Api.post('auth/password', {'password_lama': lama.text, 'password_baru': baru.text}),
        sukses: 'Password berhasil diganti',
      );
    }
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _hp;
  late final TextEditingController _alamat;

  @override
  void initState() {
    super.initState();
    final u = context.read<AppState>().user;
    _nama = TextEditingController(text: u?.nama ?? '');
    _hp = TextEditingController(text: u?.noHp ?? '');
    _alamat = TextEditingController(text: u?.alamat ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _hp.dispose();
    _alamat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(
            controller: _nama,
            decoration: deco('Nama lengkap'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _hp, keyboardType: TextInputType.phone, decoration: deco('No. HP / WhatsApp')),
          const SizedBox(height: 12),
          TextFormField(controller: _alamat, maxLines: 2, decoration: deco('Alamat')),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              final app = context.read<AppState>();
              final ok = await runBusy(
                context,
                () => app.updateProfile({'nama': _nama.text.trim(), 'no_hp': _hp.text.trim(), 'alamat': _alamat.text.trim()}),
                sukses: 'Profil diperbarui',
              );
              if (ok && context.mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ]),
      ),
    );
  }
}
