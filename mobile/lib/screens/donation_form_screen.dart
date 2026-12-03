import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'donation_detail_screen.dart';

class DonationFormScreen extends StatefulWidget {
  final Program program;
  const DonationFormScreen({super.key, required this.program});
  @override
  State<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends State<DonationFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nominal = TextEditingController();
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _email = TextEditingController();
  final _atasNama = TextEditingController();
  final _doa = TextEditingController();
  bool _anonim = false;
  bool _ikrar = false;
  int? _bankId;
  static const _preset = [50000, 100000, 250000, 500000, 1000000, 5000000];

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    final u = app.user;
    if (u != null) {
      _nama.text = u.nama;
      _hp.text = u.noHp ?? '';
      _email.text = u.email;
    }
    if (app.banks.isNotEmpty) _bankId = toI(app.banks.first['id']);
  }

  @override
  void dispose() {
    for (final c in [_nominal, _nama, _hp, _email, _atasNama, _doa]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_ikrar) {
      showMsg(context, 'Mohon centang pernyataan ikrar wakaf terlebih dahulu.', error: true);
      return;
    }
    final app = context.read<AppState>();
    Donation? result;
    final ok = await runBusy(context, () async {
      final d = await Api.post('donations/create', {
        'program_id': widget.program.id,
        'nominal': parseRupiah(_nominal.text),
        'nama_wakif': _nama.text.trim(),
        'no_hp': _hp.text.trim(),
        'email': _email.text.trim(),
        'atas_nama': _atasNama.text.trim(),
        'doa': _doa.text.trim(),
        'anonim': _anonim,
        'bank_account_id': _bankId,
      });
      result = Donation(Map<String, dynamic>.from(d));
      if (!app.loggedIn) await app.addGuestCode(result!.kode);
    });
    if (ok && mounted && result != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => DonationDetailScreen(kode: result!.kode, baru: true)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final min = app.minimalWakaf;
    return Scaffold(
      appBar: AppBar(title: const Text('Form Wakaf')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.volunteer_activism, color: kHijau),
              title: Text(widget.program.judul, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(widget.program.kategori ?? ''),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Pilih nominal wakaf', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _preset.map((n) {
              final sel = parseRupiah(_nominal.text) == n;
              return ChoiceChip(
                label: Text(rupiahSingkat(n)),
                selected: sel,
                onSelected: (_) => setState(() => _nominal.text = angka(n)),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nominal,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            decoration: deco('Nominal lainnya', prefixText: 'Rp ', helper: 'Minimal ${rupiah(min)}'),
            onChanged: (_) => setState(() {}),
            validator: (v) => parseRupiah(v ?? '') < min ? 'Nominal minimal ${rupiah(min)}' : null,
          ),
          const SizedBox(height: 20),
          const Text('Data wakif', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _nama,
            decoration: deco('Nama lengkap wakif', prefix: const Icon(Icons.person_outline)),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _hp,
            keyboardType: TextInputType.phone,
            decoration: deco('No. HP / WhatsApp', prefix: const Icon(Icons.phone_outlined)),
            validator: (v) => (v == null || v.trim().length < 8) ? 'No. HP wajib diisi untuk konfirmasi' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: deco('Email (opsional)', prefix: const Icon(Icons.email_outlined)),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _atasNama,
            decoration: deco('Diniatkan atas nama (opsional)',
                hint: 'mis. Almarhum Bapak Fulan bin Fulan', prefix: const Icon(Icons.favorite_border)),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _doa,
            maxLines: 3,
            decoration: deco('Doa dan harapan (opsional)'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _anonim,
            onChanged: (v) => setState(() => _anonim = v),
            title: const Text('Sembunyikan nama saya'),
            subtitle: const Text('Nama tampil sebagai "Hamba Allah" di daftar wakif'),
          ),
          const SizedBox(height: 8),
          const Text('Transfer ke rekening', style: TextStyle(fontWeight: FontWeight.bold)),
          if (app.banks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Rekening belum diatur oleh pengelola.', style: TextStyle(color: Colors.red)),
            ),
          ...app.banks.map((b) {
            final id = toI(b['id']);
            final sel = _bankId == id;
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: sel ? kHijau : Colors.black12, width: sel ? 2 : 1),
              ),
              child: ListTile(
                onTap: () => setState(() => _bankId = id),
                leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: kHijau),
                title: Text('${b['nama_bank']}'),
                subtitle: Text('${b['no_rekening']} a.n. ${b['atas_nama']}'),
              ),
            );
          }),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _ikrar,
            onChanged: (v) => setState(() => _ikrar = v ?? false),
            title: Text(
              'Dengan mengharap ridha Allah SWT, saya berikrar mewakafkan harta ini kepada '
              '${app.settings['nama_nazhir'] ?? app.namaLembaga} untuk dikelola sesuai peruntukan program di atas.',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: app.banks.isEmpty ? null : _submit,
            child: Text('Lanjutkan Pembayaran ${parseRupiah(_nominal.text) > 0 ? rupiah(parseRupiah(_nominal.text)) : ''}'),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
