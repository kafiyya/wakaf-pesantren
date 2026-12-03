import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

class AdminDonationsScreen extends StatefulWidget {
  final String initialStatus;
  const AdminDonationsScreen({super.key, this.initialStatus = 'semua'});
  @override
  State<AdminDonationsScreen> createState() => _AdminDonationsScreenState();
}

class _AdminDonationsScreenState extends State<AdminDonationsScreen> {
  late String _status;
  String _q = '';
  Timer? _debounce;
  late Future<List<Donation>> _f;
  static const _tabs = {
    'semua': 'Semua',
    'menunggu_verifikasi': 'Perlu Verifikasi',
    'menunggu_pembayaran': 'Belum Bayar',
    'terverifikasi': 'Terverifikasi',
    'ditolak': 'Ditolak',
  };

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _f = _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<List<Donation>> _fetch() async =>
      asList(await Api.get('admin/donations', {'status': _status, 'q': _q})).map((e) => Donation(e)).toList();

  void _reload() => setState(() => _f = _fetch());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi Wakaf')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const ManualDonationScreen()));
          _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Catat Manual'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            decoration: deco('Cari kode, nama, HP, email', prefix: const Icon(Icons.search)),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), () {
                _q = v.trim();
                _reload();
              });
            },
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: _tabs.entries
                .map((e) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _status == e.key,
                        onSelected: (_) {
                          _status = e.key;
                          _reload();
                        },
                      ),
                    ))
                .toList(),
          ),
        ),
        Expanded(
          child: FutureView<List<Donation>>(
            future: _f,
            onRetry: _reload,
            builder: (list) {
              if (list.isEmpty) return const EmptyView('Tidak ada transaksi.');
              final total = list.fold<double>(0, (a, b) => a + b.totalTransfer);
              return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  try {
                    await _f;
                  } catch (_) {}
                },
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: list.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Text('${list.length} transaksi . ${rupiah(total)}',
                            style: const TextStyle(color: Colors.black54)),
                      );
                    }
                    final d = list[i - 1];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminDonationDetail(donation: d)));
                          if (mounted) _reload();
                        },
                        title: Text(d.namaWakif, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.program, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('${d.kode} . ${tanggal(d.createdAt, jam: true)}', style: const TextStyle(fontSize: 11)),
                          const SizedBox(height: 4),
                          StatusChip(d.status),
                        ]),
                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(rupiahSingkat(d.totalTransfer), style: const TextStyle(fontWeight: FontWeight.bold, color: kHijau)),
                          if (d.bukti != null) const Icon(Icons.image_outlined, size: 16, color: Colors.black45),
                        ]),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class AdminDonationDetail extends StatefulWidget {
  final Donation donation;
  const AdminDonationDetail({super.key, required this.donation});
  @override
  State<AdminDonationDetail> createState() => _AdminDonationDetailState();
}

class _AdminDonationDetailState extends State<AdminDonationDetail> {
  late Donation d;

  @override
  void initState() {
    super.initState();
    d = widget.donation;
  }

  Future<void> _setStatus(String status) async {
    String? catatan;
    String? diterima;
    if (status == 'ditolak') {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (x) => AlertDialog(
          title: const Text('Tolak Transaksi'),
          content: TextField(
            controller: c,
            maxLines: 3,
            decoration: deco('Alasan penolakan', hint: 'mis. Dana belum masuk ke rekening'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Tolak')),
          ],
        ),
      );
      if (ok != true) return;
      catatan = c.text.trim();
    } else if (status == 'terverifikasi') {
      final c = TextEditingController(text: angka(d.totalTransfer));
      final ok = await showDialog<bool>(
        context: context,
        builder: (x) => AlertDialog(
          title: const Text('Verifikasi Wakaf'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Pastikan dana telah masuk ke rekening. Sesuaikan jumlah bila dana yang diterima berbeda.'),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahInputFormatter()],
              decoration: deco('Jumlah diterima', prefixText: 'Rp '),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Verifikasi')),
          ],
        ),
      );
      if (ok != true) return;
      diterima = '${parseRupiah(c.text)}';
    }
    if (!mounted) return;
    await runBusy(context, () async {
      final r = await Api.post('admin/donations/verify', {
        'id': d.id,
        'status': status,
        'catatan': catatan,
        'total_transfer': diterima,
      });
      d = Donation(Map<String, dynamic>.from(r));
    }, sukses: 'Status diperbarui');
    if (mounted) setState(() {});
  }

  Future<void> _hapus() async {
    if (!await confirm(context, 'Hapus Transaksi', 'Hapus transaksi ${d.kode}? Tindakan ini tidak dapat dibatalkan.',
        ok: 'Hapus', danger: true)) {
      return;
    }
    if (!mounted) return;
    final ok = await runBusy(context, () => Api.post('admin/donations/delete', {'id': d.id}), sukses: 'Transaksi dihapus');
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _wa() async {
    final hp = (d.noHp ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (hp.isEmpty) return;
    final nomor = hp.startsWith('0') ? '62${hp.substring(1)}' : hp;
    final st = statusWakaf(d.status).label;
    final text = 'Assalamu\'alaikum ${d.namaWakif}. Wakaf Anda dengan kode ${d.kode} untuk program "${d.program}" '
        'sebesar ${rupiah(d.totalTransfer)} berstatus: $st. Jazakumullah khairan.';
    await launchUrl(Uri.parse('https://wa.me/$nomor?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: Text(d.kode), actions: [
          if (!d.terverifikasi) IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline)),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: StatusChip(d.status)),
          const SizedBox(height: 10),
          Center(
            child: Text(rupiah(d.totalTransfer),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kHijau)),
          ),
          if (d.kodeUnik > 0)
            Center(child: Text('Nominal ${rupiah(d.nominal)} + kode unik ${d.kodeUnik}', style: const TextStyle(color: Colors.black54))),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                InfoRow('Program', d.program),
                InfoRow('Wakif', '${d.namaWakif}${d.anonim ? ' (anonim)' : ''}'),
                if (d.atasNama != null) InfoRow('Atas nama', d.atasNama!),
                if (d.noHp != null) InfoRow('No. HP', d.noHp!),
                if (d.email != null) InfoRow('Email', d.email!),
                InfoRow('Rekening tujuan', d.namaBank == null ? '-' : '${d.namaBank} ${d.noRekening}'),
                InfoRow('Dibuat', tanggal(d.createdAt, jam: true)),
                if (d.verifiedAt != null) InfoRow('Diproses', '${tanggal(d.verifiedAt, jam: true)} oleh ${d.diverifikasiOleh ?? '-'}'),
                if (d.catatanAdmin != null) InfoRow('Catatan', d.catatanAdmin!),
                if (d.doa != null) InfoRow('Doa', d.doa!),
              ]),
            ),
          ),
          const SectionTitle('Bukti transfer'),
          if (d.bukti == null)
            const Card(child: ListTile(leading: Icon(Icons.image_not_supported_outlined), title: Text('Belum ada bukti transfer')))
          else
            GestureDetector(
              onTap: () => openImage(context, d.bukti!),
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImage(d.bukti, height: 260, width: double.infinity)),
            ),
          const SizedBox(height: 20),
          if (!d.terverifikasi) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => _setStatus('terverifikasi'),
              icon: const Icon(Icons.verified),
              label: const Text('Verifikasi (Dana Sudah Masuk)'),
            ),
            const SizedBox(height: 8),
            if (d.status != 'ditolak')
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: Colors.red),
                onPressed: () => _setStatus('ditolak'),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Tolak'),
              ),
          ] else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () async {
                if (await confirm(context, 'Batalkan Verifikasi',
                    'Kembalikan status ke "Menunggu Verifikasi"? Gunakan hanya bila verifikasi keliru.')) {
                  _setStatus('menunggu_verifikasi');
                }
              },
              icon: const Icon(Icons.undo),
              label: const Text('Batalkan Verifikasi'),
            ),
          const SizedBox(height: 8),
          if (d.noHp != null)
            TextButton.icon(onPressed: _wa, icon: const Icon(Icons.chat_outlined), label: const Text('Kirim kabar ke wakif via WhatsApp')),
        ]),
    );
  }
}

/// Catat wakaf tunai/datang langsung (otomatis terverifikasi).
class ManualDonationScreen extends StatefulWidget {
  const ManualDonationScreen({super.key});
  @override
  State<ManualDonationScreen> createState() => _ManualDonationScreenState();
}

class _ManualDonationScreenState extends State<ManualDonationScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _nominal = TextEditingController();
  final _atasNama = TextEditingController();
  final _catatan = TextEditingController(text: 'Wakaf tunai di kantor');
  int? _programId;
  int? _bankId;
  bool _anonim = false;
  String? _bukti;
  late Future<List<Program>> _programs;

  @override
  void initState() {
    super.initState();
    _programs = _loadPrograms();
  }

  Future<List<Program>> _loadPrograms() async =>
      asList(await Api.get('programs', {'status': 'semua'})).map((e) => Program(e)).toList();

  @override
  void dispose() {
    for (final c in [_nama, _hp, _nominal, _atasNama, _catatan]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runBusy(
      context,
      () => Api.multipart('admin/donations/manual', {
        'program_id': _programId,
        'nama_wakif': _nama.text.trim(),
        'no_hp': _hp.text.trim(),
        'nominal': parseRupiah(_nominal.text),
        'atas_nama': _atasNama.text.trim(),
        'anonim': _anonim,
        'bank_account_id': _bankId,
        'catatan': _catatan.text.trim(),
      }, files: {
        'bukti': _bukti
      }),
      sukses: 'Wakaf berhasil dicatat',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final banks = context.watch<AppState>().banks;
    return Scaffold(
      appBar: AppBar(title: const Text('Catat Wakaf Manual')),
      body: FutureView<List<Program>>(
        future: _programs,
        onRetry: () => setState(() => _programs = _loadPrograms()),
        builder: (programs) => Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<int>(
              value: _programId,
              isExpanded: true,
              decoration: deco('Program'),
              items: programs
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.judul, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() => _programId = v),
              validator: (v) => v == null ? 'Pilih program' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nama,
              decoration: deco('Nama wakif'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _hp, keyboardType: TextInputType.phone, decoration: deco('No. HP (opsional)')),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nominal,
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahInputFormatter()],
              decoration: deco('Nominal', prefixText: 'Rp '),
              validator: (v) => parseRupiah(v ?? '') <= 0 ? 'Nominal wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _atasNama, decoration: deco('Diniatkan atas nama (opsional)')),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              value: _bankId,
              isExpanded: true,
              decoration: deco('Diterima melalui'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Tunai')),
                ...banks.map((b) => DropdownMenuItem<int?>(value: toI(b['id']), child: Text('${b['nama_bank']} ${b['no_rekening']}'))),
              ],
              onChanged: (v) => setState(() => _bankId = v),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _catatan, decoration: deco('Catatan')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _anonim,
              onChanged: (v) => setState(() => _anonim = v),
              title: const Text('Tampilkan sebagai Hamba Allah'),
            ),
            ImagePickField(label: 'bukti/kuitansi (opsional)', pickedPath: _bukti, onPicked: (p) => setState(() => _bukti = p)),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _save,
              child: const Text('Simpan (Langsung Terverifikasi)'),
            ),
          ]),
        ),
      ),
    );
  }
}
