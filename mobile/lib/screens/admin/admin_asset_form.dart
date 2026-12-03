import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

Future<bool?> editAsset(BuildContext context, Map<String, dynamic>? asset) {
  return Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => AssetFormScreen(asset: asset)));
}

class AssetFormScreen extends StatefulWidget {
  final Map<String, dynamic>? asset;
  const AssetFormScreen({super.key, this.asset});
  @override
  State<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends State<AssetFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nama, _luas, _lokasi, _nilai, _wakif, _aiw, _sert, _manfaat;
  String _jenis = 'tanah';
  String _status = 'digunakan';
  String? _tgl;
  int? _programId;
  String? _foto;
  late Future<List<Program>> _programs;

  @override
  void initState() {
    super.initState();
    final a = widget.asset ?? {};
    String s(String k) => a[k] == null ? '' : '${a[k]}';
    _nama = TextEditingController(text: s('nama_aset'));
    _luas = TextEditingController(text: s('luas'));
    _lokasi = TextEditingController(text: s('lokasi'));
    _nilai = TextEditingController(text: toD(a['nilai_perolehan']) > 0 ? angka(toD(a['nilai_perolehan'])) : '');
    _wakif = TextEditingController(text: s('wakif'));
    _aiw = TextEditingController(text: s('no_aiw'));
    _sert = TextEditingController(text: s('no_sertifikat'));
    _manfaat = TextEditingController(text: s('pemanfaatan'));
    _jenis = a['jenis'] as String? ?? 'tanah';
    _status = a['status'] as String? ?? 'digunakan';
    _tgl = a['tanggal_perolehan'] as String?;
    _programId = a['program_id'] == null ? null : toI(a['program_id']);
    _programs = _loadPrograms();
  }

  Future<List<Program>> _loadPrograms() async =>
      asList(await Api.get('programs', {'status': 'semua'})).map((e) => Program(e)).toList();

  @override
  void dispose() {
    for (final c in [_nama, _luas, _lokasi, _nilai, _wakif, _aiw, _sert, _manfaat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runBusy(
      context,
      () => Api.multipart('admin/assets/save', {
        'id': widget.asset?['id'],
        'nama_aset': _nama.text.trim(),
        'jenis': _jenis,
        'luas': _luas.text.trim(),
        'lokasi': _lokasi.text.trim(),
        'nilai_perolehan': parseRupiah(_nilai.text),
        'tanggal_perolehan': _tgl ?? '',
        'wakif': _wakif.text.trim(),
        'program_id': _programId,
        'no_aiw': _aiw.text.trim(),
        'no_sertifikat': _sert.text.trim(),
        'status': _status,
        'pemanfaatan': _manfaat.text.trim(),
      }, files: {
        'foto': _foto
      }),
      sukses: 'Aset disimpan',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _hapus() async {
    if (!await confirm(context, 'Hapus Aset', 'Hapus data aset ini?', ok: 'Hapus', danger: true)) return;
    if (!mounted) return;
    final ok = await runBusy(context, () => Api.post('admin/assets/delete', {'id': widget.asset!['id']}));
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.asset == null ? 'Aset Baru' : 'Ubah Aset'),
        actions: [if (widget.asset != null) IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline))],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ImagePickField(
            label: 'foto',
            currentUrl: widget.asset?['foto'] as String?,
            pickedPath: _foto,
            onPicked: (x) => setState(() => _foto = x),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nama,
            decoration: deco('Nama aset', hint: 'mis. Tanah wakaf Blok B'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _jenis,
                isExpanded: true,
                decoration: deco('Jenis'),
                items: jenisAsetLabel.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                onChanged: (v) => setState(() => _jenis = v ?? 'lainnya'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _status,
                isExpanded: true,
                decoration: deco('Status'),
                items: statusAsetLabel.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                onChanged: (v) => setState(() => _status = v ?? 'digunakan'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _luas, decoration: deco('Luas / ukuran', hint: 'mis. 1.200 m2')),
          const SizedBox(height: 12),
          TextFormField(controller: _lokasi, decoration: deco('Lokasi / alamat')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nilai,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            decoration: deco('Nilai perolehan', prefixText: 'Rp '),
          ),
          const SizedBox(height: 12),
          DateField(label: 'Tanggal perolehan', value: _tgl, onChanged: (v) => setState(() => _tgl = v)),
          const SizedBox(height: 12),
          TextFormField(controller: _wakif, decoration: deco('Nama wakif (opsional)')),
          const SizedBox(height: 12),
          FutureView<List<Program>>(
            future: _programs,
            onRetry: () => setState(() => _programs = _loadPrograms()),
            builder: (list) => DropdownButtonFormField<int?>(
              value: list.any((p) => p.id == _programId) ? _programId : null,
              isExpanded: true,
              decoration: deco('Berasal dari program (opsional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('-')),
                ...list.map((p) => DropdownMenuItem<int?>(value: p.id, child: Text(p.judul, overflow: TextOverflow.ellipsis))),
              ],
              onChanged: (v) => setState(() => _programId = v),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _aiw, decoration: deco('No. Akta Ikrar Wakaf (AIW)')),
          const SizedBox(height: 12),
          TextFormField(controller: _sert, decoration: deco('No. Sertifikat (mis. sertifikat tanah wakaf)')),
          const SizedBox(height: 12),
          TextFormField(controller: _manfaat, maxLines: 4, decoration: deco('Pemanfaatan / hasil pengelolaan')),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: const Text('Simpan Aset'),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
