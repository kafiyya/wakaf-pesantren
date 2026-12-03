import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/program_card.dart';

class AdminProgramsScreen extends StatefulWidget {
  const AdminProgramsScreen({super.key});
  @override
  State<AdminProgramsScreen> createState() => _AdminProgramsScreenState();
}

class _AdminProgramsScreenState extends State<AdminProgramsScreen> {
  late Future<List<Program>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<List<Program>> _fetch() async =>
      asList(await Api.get('programs', {'status': 'semua'})).map((e) => Program(e)).toList();

  void _reload() => setState(() => _f = _fetch());

  Future<void> _open(Program? p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ProgramFormScreen(program: p)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Program')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(null),
        icon: const Icon(Icons.add),
        label: const Text('Program Baru'),
      ),
      body: FutureView<List<Program>>(
        future: _f,
        onRetry: _reload,
        builder: (list) => list.isEmpty
            ? const EmptyView('Belum ada program. Tekan "Program Baru".')
            : ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 90),
                children: list.map((p) => ProgramCard(p, onTap: () => _open(p))).toList(),
              ),
      ),
    );
  }
}

class ProgramFormScreen extends StatefulWidget {
  final Program? program;
  const ProgramFormScreen({super.key, this.program});
  @override
  State<ProgramFormScreen> createState() => _ProgramFormScreenState();
}

class _ProgramFormScreenState extends State<ProgramFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _judul, _ringkasan, _deskripsi, _target, _lokasi;
  int? _cat;
  String? _mulai, _selesai;
  String _status = 'aktif';
  bool _unggulan = false;
  String? _gambarBaru;
  Program? _p;

  @override
  void initState() {
    super.initState();
    _p = widget.program;
    final p = _p;
    _judul = TextEditingController(text: p?.judul ?? '');
    _ringkasan = TextEditingController(text: p?.ringkasan ?? '');
    _deskripsi = TextEditingController(text: p?.deskripsi ?? '');
    _target = TextEditingController(text: p == null || p.target == 0 ? '' : angka(p.target));
    _lokasi = TextEditingController(text: p?.lokasi ?? '');
    _cat = p?.categoryId;
    _mulai = p?.tanggalMulai ?? tglIso(DateTime.now());
    _selesai = p?.tanggalSelesai;
    _status = p?.status ?? 'aktif';
    _unggulan = p?.unggulan ?? false;
    if (p != null) _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final d = Program(Map<String, dynamic>.from(await Api.get('program', {'id': _p!.id})));
      if (mounted) setState(() => _p = d);
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [_judul, _ringkasan, _deskripsi, _target, _lokasi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runBusy(context, () async {
      final r = await Api.multipart('admin/programs/save', {
        'id': _p?.id,
        'category_id': _cat,
        'judul': _judul.text.trim(),
        'ringkasan': _ringkasan.text.trim(),
        'deskripsi': _deskripsi.text.trim(),
        'target_dana': parseRupiah(_target.text),
        'lokasi': _lokasi.text.trim(),
        'tanggal_mulai': _mulai ?? '',
        'tanggal_selesai': _selesai ?? '',
        'status': _status,
        'unggulan': _unggulan,
      }, files: {
        'gambar': _gambarBaru
      });
      _p = Program(Map<String, dynamic>.from(r));
      _gambarBaru = null;
    }, sukses: 'Program disimpan');
    if (ok && mounted) {
      setState(() {});
      _loadDetail();
    }
  }

  Future<void> _hapus() async {
    if (!await confirm(context, 'Hapus Program', 'Hapus program "${_p!.judul}"?', ok: 'Hapus', danger: true)) return;
    if (!mounted) return;
    final ok = await runBusy(context, () => Api.post('admin/programs/delete', {'id': _p!.id}), sukses: 'Program dihapus');
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _editUpdate(Map<String, dynamic>? u) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => UpdateFormScreen(programId: _p!.id, update: u)),
    );
    if (changed == true) _loadDetail();
  }

  @override
  Widget build(BuildContext context) {
    final cats = context.watch<AppState>().categories;
    final p = _p;
    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? 'Program Baru' : 'Ubah Program'),
        actions: [if (p != null) IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline))],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ImagePickField(label: 'gambar', currentUrl: p?.gambar, pickedPath: _gambarBaru, onPicked: (x) => setState(() => _gambarBaru = x)),
          const SizedBox(height: 14),
          TextFormField(
            controller: _judul,
            decoration: deco('Judul program'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: cats.any((c) => toI(c['id']) == _cat) ? _cat : null,
            isExpanded: true,
            decoration: deco('Kategori'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Tanpa kategori')),
              ...cats.map((c) => DropdownMenuItem<int?>(value: toI(c['id']), child: Text('${c['nama']}'))),
            ],
            onChanged: (v) => setState(() => _cat = v),
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _ringkasan, maxLines: 2, decoration: deco('Ringkasan singkat')),
          const SizedBox(height: 12),
          TextFormField(controller: _deskripsi, maxLines: 6, decoration: deco('Deskripsi lengkap')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _target,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            decoration: deco('Target dana', prefixText: 'Rp ', helper: 'Kosongkan bila tanpa target'),
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _lokasi, decoration: deco('Lokasi')),
          const SizedBox(height: 12),
          DateField(label: 'Tanggal mulai', value: _mulai, onChanged: (v) => setState(() => _mulai = v)),
          const SizedBox(height: 12),
          DateField(label: 'Tanggal berakhir (opsional)', value: _selesai, onChanged: (v) => setState(() => _selesai = v)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _status,
            decoration: deco('Status'),
            items: statusProgramLabel.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (v) => setState(() => _status = v ?? 'aktif'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _unggulan,
            onChanged: (v) => setState(() => _unggulan = v),
            title: const Text('Tampilkan sebagai program unggulan'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: const Text('Simpan Program'),
          ),
          if (p != null) ...[
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                title: Text('Terkumpul ${rupiah(p.terkumpul)}'),
                subtitle: Text('${p.jumlahWakif} wakif . disalurkan ${rupiah(p.disalurkan)}'),
              ),
            ),
            SectionTitle(
              'Kabar & Laporan Penyaluran',
              trailing: TextButton.icon(onPressed: () => _editUpdate(null), icon: const Icon(Icons.add), label: const Text('Tambah')),
            ),
            if (p.updates.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Belum ada kabar. Laporkan perkembangan dan penyaluran agar wakif mengetahui manfaat wakafnya.',
                    style: TextStyle(color: Colors.black54)),
              ),
            ...p.updates.map((u) => Card(
                  child: ListTile(
                    onTap: () => _editUpdate(u),
                    title: Text('${u['judul']}'),
                    subtitle: Text(
                        '${tanggal(u['tanggal'])}${toD(u['dana_disalurkan']) > 0 ? ' . ${rupiah(toD(u['dana_disalurkan']))}' : ''}'),
                    trailing: const Icon(Icons.edit_outlined),
                  ),
                )),
          ],
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class UpdateFormScreen extends StatefulWidget {
  final int programId;
  final Map<String, dynamic>? update;
  const UpdateFormScreen({super.key, required this.programId, this.update});
  @override
  State<UpdateFormScreen> createState() => _UpdateFormScreenState();
}

class _UpdateFormScreenState extends State<UpdateFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _judul, _isi, _dana;
  String? _tgl;
  String? _gambar;

  @override
  void initState() {
    super.initState();
    final u = widget.update;
    _judul = TextEditingController(text: '${u?['judul'] ?? ''}');
    _isi = TextEditingController(text: '${u?['isi'] ?? ''}');
    final dana = toD(u?['dana_disalurkan']);
    _dana = TextEditingController(text: dana > 0 ? angka(dana) : '');
    _tgl = u?['tanggal'] as String? ?? tglIso(DateTime.now());
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    _dana.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runBusy(
      context,
      () => Api.multipart('admin/updates/save', {
        'id': widget.update?['id'],
        'program_id': widget.programId,
        'judul': _judul.text.trim(),
        'isi': _isi.text.trim(),
        'dana_disalurkan': parseRupiah(_dana.text),
        'tanggal': _tgl,
      }, files: {
        'gambar': _gambar
      }),
      sukses: 'Kabar disimpan',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _hapus() async {
    if (!await confirm(context, 'Hapus Kabar', 'Hapus kabar ini?', ok: 'Hapus', danger: true)) return;
    if (!mounted) return;
    final ok = await runBusy(context, () => Api.post('admin/updates/delete', {'id': widget.update!['id']}));
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.update == null ? 'Kabar Baru' : 'Ubah Kabar'),
        actions: [if (widget.update != null) IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline))],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ImagePickField(
            label: 'foto',
            currentUrl: widget.update?['gambar'] as String?,
            pickedPath: _gambar,
            onPicked: (x) => setState(() => _gambar = x),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _judul,
            decoration: deco('Judul kabar', hint: 'mis. Pengecoran lantai 2 selesai'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _isi, maxLines: 6, decoration: deco('Isi kabar')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _dana,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            decoration: deco('Dana disalurkan/dibelanjakan (opsional)', prefixText: 'Rp '),
          ),
          const SizedBox(height: 12),
          DateField(label: 'Tanggal', value: _tgl, clearable: false, onChanged: (v) => setState(() => _tgl = v)),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: const Text('Simpan'),
          ),
        ]),
      ),
    );
  }
}
