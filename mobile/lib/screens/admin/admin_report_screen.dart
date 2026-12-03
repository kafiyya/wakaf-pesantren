import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../services/pdf_service.dart';
import '../../widgets/common.dart';

class AdminReportScreen extends StatefulWidget {
  const AdminReportScreen({super.key});
  @override
  State<AdminReportScreen> createState() => _AdminReportScreenState();
}

class _AdminReportScreenState extends State<AdminReportScreen> {
  late DateTimeRange _range;
  Future<Map<String, dynamic>>? _f;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: DateTime(now.year, now.month, now.day));
    _f = _fetch();
  }

  Future<Map<String, dynamic>> _fetch() async => Map<String, dynamic>.from(
        await Api.get('admin/report', {'from': tglIso(_range.start), 'to': tglIso(_range.end)}),
      );

  void _load() => setState(() => _f = _fetch());

  static const _presets = {'bulan': 'Bulan ini', 'lalu': 'Bulan lalu', 'tahun': 'Tahun ini', 'semua': 'Semua'};

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _range,
    );
    if (r != null) {
      _range = r;
      _load();
    }
  }

  void _preset(String p) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (p) {
      case 'bulan':
        _range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: today);
        break;
      case 'lalu':
        _range = DateTimeRange(start: DateTime(now.year, now.month - 1, 1), end: DateTime(now.year, now.month, 0));
        break;
      case 'tahun':
        _range = DateTimeRange(start: DateTime(now.year, 1, 1), end: today);
        break;
      case 'semua':
        _range = DateTimeRange(start: DateTime(2015, 1, 1), end: today);
        break;
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppState>().settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Wakaf')),
      body: Column(children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: ListTile(
            leading: const Icon(Icons.date_range, color: kHijau),
            title: Text('${tanggal(tglIso(_range.start))} s.d. ${tanggal(tglIso(_range.end))}'),
            trailing: const Icon(Icons.edit_calendar),
            onTap: _pickRange,
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final e in _presets.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ActionChip(label: Text(e.value), onPressed: () => _preset(e.key)),
              ),
          ]),
        ),
        Expanded(
          child: _f == null
              ? const SizedBox.shrink()
              : FutureView<Map<String, dynamic>>(
                  future: _f!,
                  onRetry: _load,
                  builder: (r) {
                    final items = asList(r['items']).map((e) => Donation(e)).toList();
                    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(children: [
                          _box('Penerimaan', rupiah(toD(r['total_penerimaan']))),
                          _box('Transaksi', angka(toI(r['jumlah_transaksi']))),
                          _box('Penyaluran', rupiah(toD(r['total_penyaluran']))),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Row(children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => PdfService.laporan(r, settings),
                              icon: const Icon(Icons.print),
                              label: const Text('Cetak PDF'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => PdfService.laporan(r, settings, share: true),
                              icon: const Icon(Icons.share),
                              label: const Text('Bagikan'),
                            ),
                          ),
                        ]),
                      ),
                      const SectionTitle('Per Program'),
                      ...asList(r['per_program']).map((p) => ListTile(
                            dense: true,
                            title: Text('${p['program']}'),
                            subtitle: Text('${toI(p['transaksi'])} transaksi'),
                            trailing: Text(rupiah(toD(p['total'])), style: const TextStyle(fontWeight: FontWeight.bold)),
                          )),
                      const SectionTitle('Rincian Penerimaan'),
                      if (items.isEmpty) const EmptyView('Tidak ada penerimaan pada periode ini.'),
                      ...items.map((d) => ListTile(
                            dense: true,
                            title: Text(d.anonim ? '${d.namaWakif} (anonim)' : d.namaWakif),
                            subtitle: Text('${tanggal(d.verifiedAt ?? d.createdAt)} . ${d.program}',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: Text(rupiah(d.totalTransfer)),
                          )),
                    ]);
                  },
                ),
        ),
      ]),
    );
  }

  Widget _box(String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              const SizedBox(height: 2),
              FittedBox(child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
            ]),
          ),
        ),
      );
}
