import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';

/// Daftar aset wakaf (transparansi publik). Bila [onEdit] diisi, dipakai di panel admin.
class AssetsScreen extends StatefulWidget {
  final Future<bool?> Function(Map<String, dynamic>? asset)? onEdit;
  const AssetsScreen({super.key, this.onEdit});
  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {
  late Future<List<Map<String, dynamic>>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<List<Map<String, dynamic>>> _fetch() async => asList(await Api.get('assets'));

  void _reload() => setState(() => _f = _fetch());

  Future<void> _edit(Map<String, dynamic>? a) async {
    final changed = await widget.onEdit!(a);
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.onEdit != null;
    return Scaffold(
      appBar: AppBar(title: Text(admin ? 'Kelola Aset Wakaf' : 'Aset Wakaf')),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () => _edit(null), icon: const Icon(Icons.add), label: const Text('Tambah Aset'))
          : null,
      body: FutureView<List<Map<String, dynamic>>>(
        future: _f,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) return const EmptyView('Belum ada data aset wakaf.', icon: Icons.inventory_2_outlined);
          final total = list.fold<double>(0, (a, b) => a + toD(b['nilai_perolehan']));
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _f;
              } catch (_) {}
            },
            child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
              Card(
                margin: const EdgeInsets.all(16),
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined, color: kHijau),
                  title: Text(rupiah(total), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Total nilai perolehan ${list.length} aset wakaf'),
                ),
              ),
              ...list.map((a) => Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: admin ? () => _edit(a) : () => _detail(a),
                      child: Row(children: [
                        NetImage(a['foto'] as String?, width: 90, height: 96, placeholder: Icons.landscape_outlined),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${a['nama_aset']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(
                                '${jenisAsetLabel[a['jenis']] ?? a['jenis']}'
                                '${a['luas'] != null ? ' . ${a['luas']}' : ''}',
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                              if (a['lokasi'] != null)
                                Text('${a['lokasi']}',
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              Row(children: [
                                Expanded(
                                  child: Text(rupiahSingkat(toD(a['nilai_perolehan'])),
                                      style: const TextStyle(color: kHijau, fontWeight: FontWeight.w600)),
                                ),
                                Text(statusAsetLabel[a['status']] ?? '${a['status']}',
                                    style: const TextStyle(fontSize: 11, color: kEmas, fontWeight: FontWeight.bold)),
                              ]),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  )),
            ]),
          );
        },
      ),
    );
  }

  void _detail(Map<String, dynamic> a) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (a['foto'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: NetImage(a['foto'] as String?, height: 180, width: double.infinity),
              ),
            const SizedBox(height: 12),
            Text('${a['nama_aset']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            InfoRow('Jenis', jenisAsetLabel[a['jenis']] ?? '${a['jenis']}'),
            if (a['luas'] != null) InfoRow('Luas/Ukuran', '${a['luas']}'),
            if (a['lokasi'] != null) InfoRow('Lokasi', '${a['lokasi']}'),
            InfoRow('Nilai perolehan', rupiah(toD(a['nilai_perolehan']))),
            if (a['tanggal_perolehan'] != null) InfoRow('Tanggal', tanggal(a['tanggal_perolehan'])),
            if (a['wakif'] != null) InfoRow('Wakif', '${a['wakif']}'),
            if (a['program'] != null) InfoRow('Dari program', '${a['program']}'),
            if (a['no_aiw'] != null) InfoRow('No. AIW', '${a['no_aiw']}'),
            if (a['no_sertifikat'] != null) InfoRow('No. Sertifikat', '${a['no_sertifikat']}'),
            InfoRow('Status', statusAsetLabel[a['status']] ?? '${a['status']}'),
            if (a['pemanfaatan'] != null) ...[
              const SizedBox(height: 8),
              const Text('Pemanfaatan', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('${a['pemanfaatan']}', style: const TextStyle(height: 1.4)),
            ],
          ]),
        ),
      ),
    );
  }
}
