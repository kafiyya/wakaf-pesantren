import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'donation_form_screen.dart';

class ProgramDetailScreen extends StatefulWidget {
  final int programId;
  const ProgramDetailScreen({super.key, required this.programId});
  @override
  State<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends State<ProgramDetailScreen> {
  late Future<Program> _f;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<Program> _fetch() async => Program(Map<String, dynamic>.from(await Api.get('program', {'id': widget.programId})));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Program>(
      future: _f,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        if (s.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView('${s.error}', onRetry: () => setState(() => _f = _fetch())),
          );
        }
        return _body(s.data!);
      },
    );
  }

  Widget _body(Program p) {
    final aktif = p.status == 'aktif';
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Program')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            icon: const Icon(Icons.volunteer_activism),
            label: Text(aktif ? 'Wakaf Sekarang' : 'Program ${statusProgramLabel[p.status] ?? ''}'),
            onPressed: aktif
                ? () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => DonationFormScreen(program: p)));
                    if (mounted) setState(() => _f = _fetch());
                  }
                : null,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _f = _fetch());
          try {
            await _f;
          } catch (_) {}
        },
        child: ListView(children: [
          GestureDetector(
            onTap: p.gambar != null ? () => openImage(context, p.gambar!) : null,
            child: NetImage(p.gambar, height: 220, width: double.infinity),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (p.kategori != null)
                Text(p.kategori!, style: const TextStyle(color: kHijau, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(p.judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              if (p.lokasi != null) ...[
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.place_outlined, size: 16, color: Colors.black54),
                  const SizedBox(width: 4),
                  Expanded(child: Text(p.lokasi!, style: const TextStyle(color: Colors.black54))),
                ]),
              ],
              const SizedBox(height: 16),
              Text(rupiah(p.terkumpul), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kHijau)),
              Text(p.target > 0 ? 'terkumpul dari target ${rupiah(p.target)}' : 'terkumpul (tanpa batas target)',
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 10),
              ProgressLine(p.persen),
              const SizedBox(height: 12),
              Row(children: [
                _mini(Icons.people_outline, '${p.jumlahWakif}', 'Wakif'),
                _mini(Icons.percent, p.persen.toStringAsFixed(1), 'Tercapai'),
                _mini(Icons.schedule, p.sisaHari == null ? 'Tanpa batas' : '${p.sisaHari}', 'Hari lagi'),
              ]),
              if (p.disalurkan > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: kEmas.withAlpha(30), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.local_shipping_outlined, color: kEmas),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Telah disalurkan/dimanfaatkan: ${rupiah(p.disalurkan)}')),
                  ]),
                ),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: [
                const ButtonSegment(value: 0, label: Text('Keterangan')),
                ButtonSegment(value: 1, label: Text('Kabar (${p.updates.length})')),
                ButtonSegment(value: 2, label: Text('Doa (${p.wakifTerbaru.length})')),
              ],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          const SizedBox(height: 8),
          if (_tab == 0)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (p.ringkasan.isNotEmpty)
                  Text(p.ringkasan, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
                const SizedBox(height: 8),
                Text(p.deskripsi.isEmpty ? '-' : p.deskripsi, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 16),
                if (p.tanggalMulai != null) InfoRow('Mulai', tanggal(p.tanggalMulai)),
                if (p.tanggalSelesai != null) InfoRow('Berakhir', tanggal(p.tanggalSelesai)),
              ]),
            ),
          if (_tab == 1) ..._updates(p),
          if (_tab == 2) ..._wakif(p),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _mini(IconData icon, String value, String label) => Expanded(
        child: Column(children: [
          Icon(icon, color: kHijau, size: 20),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      );

  List<Widget> _updates(Program p) {
    if (p.updates.isEmpty) return [const EmptyView('Belum ada kabar terbaru.', icon: Icons.campaign_outlined)];
    return p.updates
        .map((u) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              clipBehavior: Clip.antiAlias,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (u['gambar'] != null)
                  GestureDetector(
                    onTap: () => openImage(context, '${u['gambar']}'),
                    child: NetImage(u['gambar'] as String?, height: 160, width: double.infinity),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tanggal(u['tanggal']), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 4),
                    Text('${u['judul']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (u['isi'] != null) ...[const SizedBox(height: 6), Text('${u['isi']}', style: const TextStyle(height: 1.4))],
                    if (toD(u['dana_disalurkan']) > 0) ...[
                      const SizedBox(height: 8),
                      Text('Dana disalurkan: ${rupiah(toD(u['dana_disalurkan']))}',
                          style: const TextStyle(color: kHijau, fontWeight: FontWeight.w600)),
                    ],
                  ]),
                ),
              ]),
            ))
        .toList();
  }

  List<Widget> _wakif(Program p) {
    if (p.wakifTerbaru.isEmpty) {
      return [const EmptyView('Jadilah wakif pertama untuk program ini.', icon: Icons.favorite_border)];
    }
    return p.wakifTerbaru
        .map((w) => ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0x220B7A4B), child: Icon(Icons.person, color: kHijau)),
              title: Text('${w['nama']}'),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${rupiah(toD(w['nominal']))} . ${tanggal(w['waktu'])}'),
                if (w['doa'] != null && '${w['doa']}'.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('"${w['doa']}"', style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.black87)),
                  ),
              ]),
              isThreeLine: w['doa'] != null && '${w['doa']}'.isNotEmpty,
            ))
        .toList();
  }
}
