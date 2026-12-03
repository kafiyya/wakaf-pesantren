import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';

// =================== REKENING ===================

class AdminBanksScreen extends StatefulWidget {
  const AdminBanksScreen({super.key});
  @override
  State<AdminBanksScreen> createState() => _AdminBanksScreenState();
}

class _AdminBanksScreenState extends State<AdminBanksScreen> {
  late Future<List<Map<String, dynamic>>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<List<Map<String, dynamic>>> _fetch() async => asList(await Api.get('admin/banks'));
  void _reload() => setState(() => _f = _fetch());

  Future<void> _edit(Map<String, dynamic>? b) async {
    final bank = TextEditingController(text: '${b?['nama_bank'] ?? ''}');
    final no = TextEditingController(text: '${b?['no_rekening'] ?? ''}');
    final an = TextEditingController(text: '${b?['atas_nama'] ?? ''}');
    bool aktif = b == null ? true : b['aktif'] == true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(b == null ? 'Tambah Rekening' : 'Ubah Rekening'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: bank, decoration: deco('Nama bank', hint: 'mis. Bank Syariah Indonesia')),
              const SizedBox(height: 10),
              TextField(controller: no, keyboardType: TextInputType.number, decoration: deco('Nomor rekening')),
              const SizedBox(height: 10),
              TextField(controller: an, decoration: deco('Atas nama')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: aktif,
                onChanged: (v) => set(() => aktif = v),
                title: const Text('Aktif'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final saved = await runBusy(
      context,
      () => Api.post('admin/banks/save', {
        'id': b?['id'],
        'nama_bank': bank.text.trim(),
        'no_rekening': no.text.trim(),
        'atas_nama': an.text.trim(),
        'aktif': aktif,
      }),
      sukses: 'Rekening disimpan',
    );
    if (saved) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rekening Penerimaan')),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(null), child: const Icon(Icons.add)),
      body: FutureView<List<Map<String, dynamic>>>(
        future: _f,
        onRetry: _reload,
        builder: (list) => list.isEmpty
            ? const EmptyView('Belum ada rekening.')
            : ListView(
                padding: const EdgeInsets.only(bottom: 80),
                children: list
                    .map((b) => Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                          child: ListTile(
                            leading: Icon(Icons.account_balance, color: b['aktif'] == true ? kHijau : Colors.grey),
                            title: Text('${b['nama_bank']}'),
                            subtitle: Text('${b['no_rekening']} a.n. ${b['atas_nama']}${b['aktif'] == true ? '' : ' (nonaktif)'}'),
                            onTap: () => _edit(b),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                if (!await confirm(context, 'Hapus Rekening',
                                    'Rekening yang sudah dipakai transaksi hanya akan dinonaktifkan.',
                                    ok: 'Hapus', danger: true)) {
                                  return;
                                }
                                if (!context.mounted) return;
                                if (await runBusy(context, () => Api.post('admin/banks/delete', {'id': b['id']}))) _reload();
                              },
                            ),
                          ),
                        ))
                    .toList(),
              ),
      ),
    );
  }
}

// =================== KATEGORI ===================

class AdminCategoriesScreen extends StatelessWidget {
  const AdminCategoriesScreen({super.key});

  Future<void> _edit(BuildContext context, Map<String, dynamic>? k) async {
    final app = context.read<AppState>();
    final nama = TextEditingController(text: '${k?['nama'] ?? ''}');
    final urutan = TextEditingController(text: '${k?['urutan'] ?? app.categories.length + 1}');
    String ikon = '${k?['ikon'] ?? 'lainnya'}';
    if (!ikonKategoriPilihan.contains(ikon)) ikon = 'lainnya';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(k == null ? 'Tambah Kategori' : 'Ubah Kategori'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: nama, decoration: deco('Nama kategori')),
              const SizedBox(height: 10),
              TextField(controller: urutan, keyboardType: TextInputType.number, decoration: deco('Urutan tampil')),
              const SizedBox(height: 10),
              const Text('Ikon'),
              Wrap(
                spacing: 6,
                children: ikonKategoriPilihan
                    .map((i) => ChoiceChip(
                          label: Icon(ikonKategori(i), size: 20),
                          selected: ikon == i,
                          onSelected: (_) => set(() => ikon = i),
                        ))
                    .toList(),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final saved = await runBusy(
      context,
      () => Api.post('admin/categories/save', {
        'id': k?['id'],
        'nama': nama.text.trim(),
        'ikon': ikon,
        'urutan': int.tryParse(urutan.text) ?? 0,
      }),
      sukses: 'Kategori disimpan',
    );
    if (saved) await app.loadInfo();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori Wakaf')),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(context, null), child: const Icon(Icons.add)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 80),
        children: app.categories
            .map((k) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: kHijau.withAlpha(25),
                    child: Icon(ikonKategori(k['ikon'] as String?), color: kHijau),
                  ),
                  title: Text('${k['nama']}'),
                  subtitle: Text('Urutan ${k['urutan']}'),
                  onTap: () => _edit(context, k),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (!await confirm(context, 'Hapus Kategori',
                          'Program dalam kategori ini akan menjadi tanpa kategori.', ok: 'Hapus', danger: true)) {
                        return;
                      }
                      if (!context.mounted) return;
                      if (await runBusy(context, () => Api.post('admin/categories/delete', {'id': k['id']}))) {
                        await app.loadInfo();
                      }
                    },
                  ),
                ))
            .toList(),
      ),
    );
  }
}

// =================== PENGGUNA ===================

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _q = '';
  Timer? _debounce;
  late Future<List<Map<String, dynamic>>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetch() async => asList(await Api.get('admin/users', {'q': _q}));
  void _reload() => setState(() => _f = _fetch());

  Future<void> _edit(Map<String, dynamic> u) async {
    final me = context.read<AppState>().user;
    if (me != null && me.id == toI(u['id'])) {
      showMsg(context, 'Ubah data akun Anda sendiri melalui menu Akun.');
      return;
    }
    String role = '${u['role']}';
    bool aktif = u['aktif'] == true;
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('${u['nama']}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${u['email']}\n${u['no_hp'] ?? ''}'),
              const SizedBox(height: 4),
              Text('Total wakaf: ${rupiah(toD(u['total_wakaf']))}'),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'wakif', label: Text('Wakif')),
                  ButtonSegment(value: 'admin', label: Text('Admin')),
                ],
                selected: {role},
                onSelectionChanged: (s) => set(() => role = s.first),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: aktif,
                onChanged: (v) => set(() => aktif = v),
                title: const Text('Akun aktif'),
              ),
              TextField(controller: pass, decoration: deco('Reset password (opsional)', hint: 'Isi untuk mengganti')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final saved = await runBusy(
      context,
      () => Api.post('admin/users/save', {
        'id': u['id'],
        'role': role,
        'aktif': aktif,
        'password_baru': pass.text.trim(),
      }),
      sukses: 'Pengguna diperbarui',
    );
    if (saved) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengguna')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: deco('Cari nama, email, HP', prefix: const Icon(Icons.search)),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), () {
                _q = v.trim();
                _reload();
              });
            },
          ),
        ),
        Expanded(
          child: FutureView<List<Map<String, dynamic>>>(
            future: _f,
            onRetry: _reload,
            builder: (list) => list.isEmpty
                ? const EmptyView('Tidak ada pengguna.')
                : ListView(
                    children: list
                        .map((u) => ListTile(
                              leading: CircleAvatar(
                                backgroundColor: u['role'] == 'admin' ? kEmas : kHijau,
                                child: Icon(u['role'] == 'admin' ? Icons.admin_panel_settings : Icons.person, color: Colors.white),
                              ),
                              title: Text('${u['nama']}${u['aktif'] == true ? '' : ' (nonaktif)'}'),
                              subtitle: Text('${u['email']}'),
                              trailing: Text(rupiahSingkat(toD(u['total_wakaf'])), style: const TextStyle(color: kHijau)),
                              onTap: () => _edit(u),
                            ))
                        .toList(),
                  ),
          ),
        ),
      ]),
    );
  }
}

// =================== PENGATURAN ===================

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});
  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  static const _fields = {
    'nama_lembaga': 'Nama lembaga / pesantren',
    'nama_nazhir': 'Nama nazhir (tertera di sertifikat)',
    'no_bwi': 'No. pendaftaran nazhir (BWI/KUA)',
    'alamat': 'Alamat',
    'telepon': 'Telepon',
    'whatsapp': 'WhatsApp konfirmasi (format 628xxx)',
    'email': 'Email',
    'tentang': 'Tentang lembaga',
  };
  final _c = <String, TextEditingController>{};
  final _minimal = TextEditingController();
  bool _kodeUnik = true;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    for (final k in _fields.keys) {
      _c[k] = TextEditingController(text: '${s[k] ?? ''}');
    }
    _minimal.text = angka(toD(s['minimal_wakaf'] ?? 10000));
    _kodeUnik = '${s['kode_unik'] ?? '1'}' == '1';
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _minimal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final body = <String, dynamic>{for (final e in _c.entries) e.key: e.value.text.trim()};
    body['minimal_wakaf'] = '${parseRupiah(_minimal.text)}';
    body['kode_unik'] = _kodeUnik ? '1' : '0';
    final ok = await runBusy(context, () async {
      await Api.post('admin/settings/save', body);
      await app.loadInfo();
    }, sukses: 'Pengaturan disimpan');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Lembaga')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ..._fields.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _c[e.key],
                maxLines: e.key == 'tentang' || e.key == 'alamat' ? 3 : 1,
                keyboardType: e.key == 'whatsapp' || e.key == 'telepon' ? TextInputType.phone : TextInputType.text,
                decoration: deco(e.value),
              ),
            )),
        TextField(
          controller: _minimal,
          keyboardType: TextInputType.number,
          inputFormatters: [RupiahInputFormatter()],
          decoration: deco('Minimal nominal wakaf', prefixText: 'Rp '),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _kodeUnik,
          onChanged: (v) => setState(() => _kodeUnik = v),
          title: const Text('Gunakan kode unik transfer'),
          subtitle: const Text('Menambah 1 s.d. 499 rupiah agar transfer mudah dicocokkan saat verifikasi'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _save,
          child: const Text('Simpan Pengaturan'),
        ),
      ]),
    );
  }
}
