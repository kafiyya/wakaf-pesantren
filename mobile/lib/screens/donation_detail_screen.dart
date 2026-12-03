import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../services/pdf_service.dart';
import '../widgets/common.dart';

class DonationDetailScreen extends StatefulWidget {
  final String kode;
  final bool baru;
  const DonationDetailScreen({super.key, required this.kode, this.baru = false});
  @override
  State<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends State<DonationDetailScreen> {
  late Future<Donation> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<Donation> _fetch() async => Donation(Map<String, dynamic>.from(await Api.get('donation', {'kode': widget.kode})));

  void _reload() => setState(() => _f = _fetch());

  Future<void> _upload(Donation d) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
        ]),
      ),
    );
    if (src == null) return;
    final img = await ImagePicker().pickImage(source: src, imageQuality: 75, maxWidth: 1600);
    if (img == null || !mounted) return;
    final ok = await runBusy(
      context,
      () => Api.multipart('donations/upload', {'kode': d.kode}, files: {'bukti': img.path}),
      sukses: 'Bukti transfer terkirim. Menunggu verifikasi pengelola.',
    );
    if (ok) _reload();
  }

  Future<void> _whatsapp(Donation d) async {
    final wa = '${context.read<AppState>().settings['whatsapp'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
    if (wa.isEmpty) {
      showMsg(context, 'Nomor WhatsApp pengelola belum diatur.', error: true);
      return;
    }
    final text = 'Assalamu\'alaikum. Saya ingin konfirmasi wakaf.\n'
        'Kode: ${d.kode}\nProgram: ${d.program}\nNama: ${d.namaWakif}\nJumlah: ${rupiah(d.totalTransfer)}';
    final uri = Uri.parse('https://wa.me/$wa?text=${Uri.encodeComponent(text)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showMsg(context, 'Tidak dapat membuka WhatsApp.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Wakaf'), actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))]),
      body: FutureView<Donation>(
        future: _f,
        onRetry: _reload,
        builder: (d) => RefreshIndicator(
          onRefresh: () async {
            _reload();
            try {
              await _f;
            } catch (_) {}
          },
          child: _content(d, app),
        ),
      ),
    );
  }

  Widget _content(Donation d, AppState app) {
    final st = statusWakaf(d.status);
    final perluBayar = d.status == 'menunggu_pembayaran' || d.status == 'ditolak';
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (widget.baru)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: kHijau.withAlpha(25), borderRadius: BorderRadius.circular(12)),
          child: const Text(
            'Jazakumullah khairan. Niat wakaf Anda telah tercatat. Silakan selesaikan transfer sesuai jumlah di bawah, '
            'lalu unggah bukti transfer.',
            style: TextStyle(height: 1.4),
          ),
        ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Icon(st.icon, color: st.color, size: 42),
            const SizedBox(height: 6),
            Text(st.label, style: TextStyle(color: st.color, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 14),
            const Text('Jumlah yang harus ditransfer', style: TextStyle(color: Colors.black54)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(rupiah(d.totalTransfer), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kHijau)),
              IconButton(
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () => copyText(context, d.totalTransfer.toStringAsFixed(0), 'Jumlah transfer'),
              ),
            ]),
            if (d.kodeUnik > 0)
              Text(
                'Termasuk kode unik ${d.kodeUnik} untuk memudahkan verifikasi. Selisih ini ikut tercatat sebagai wakaf.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
          ]),
        ),
      ),
      if (d.status == 'ditolak' && d.catatanAdmin != null)
        Card(
          color: const Color(0xFFFFEBEE),
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.red),
            title: const Text('Catatan pengelola'),
            subtitle: Text(d.catatanAdmin!),
          ),
        ),
      if (d.noRekening != null)
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_balance, color: kHijau),
            title: Text(d.namaBank ?? ''),
            subtitle: Text('${d.noRekening}\na.n. ${d.rekeningAtasNama ?? ''}'),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () => copyText(context, d.noRekening!, 'Nomor rekening'),
            ),
          ),
        )
      else if (perluBayar)
        ...app.banks.map((b) => Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance, color: kHijau),
                title: Text('${b['nama_bank']}'),
                subtitle: Text('${b['no_rekening']} a.n. ${b['atas_nama']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () => copyText(context, '${b['no_rekening']}', 'Nomor rekening'),
                ),
              ),
            )),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            InfoRow('Kode', d.kode,
                trailing: InkWell(onTap: () => copyText(context, d.kode, 'Kode'), child: const Icon(Icons.copy, size: 16))),
            InfoRow('Program', d.program),
            InfoRow('Nama wakif', d.anonim ? '${d.namaWakif} (disembunyikan)' : d.namaWakif),
            if (d.atasNama != null) InfoRow('Atas nama', d.atasNama!),
            InfoRow('Nominal', rupiah(d.nominal)),
            InfoRow('Tanggal', tanggal(d.createdAt, jam: true)),
            if (d.verifiedAt != null && d.terverifikasi) InfoRow('Diverifikasi', tanggal(d.verifiedAt, jam: true)),
            if (d.doa != null) InfoRow('Doa', d.doa!),
          ]),
        ),
      ),
      if (d.bukti != null) ...[
        const SectionTitle('Bukti transfer'),
        GestureDetector(
          onTap: () => openImage(context, d.bukti!),
          child: ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImage(d.bukti, height: 200, width: double.infinity)),
        ),
      ],
      const SizedBox(height: 16),
      if (d.status != 'terverifikasi') ...[
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _upload(d),
          icon: const Icon(Icons.upload_file),
          label: Text(d.bukti == null ? 'Unggah Bukti Transfer' : 'Ganti Bukti Transfer'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _whatsapp(d),
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Konfirmasi via WhatsApp'),
        ),
      ],
      if (d.terverifikasi) ...[
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: kEmas),
          onPressed: () => PdfService.sertifikat(d, app.settings),
          icon: const Icon(Icons.workspace_premium),
          label: const Text('Lihat / Cetak Sertifikat Wakaf'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => PdfService.sertifikat(d, app.settings, share: true),
          icon: const Icon(Icons.share),
          label: const Text('Bagikan Sertifikat (PDF)'),
        ),
      ],
      const SizedBox(height: 24),
    ]);
  }
}
