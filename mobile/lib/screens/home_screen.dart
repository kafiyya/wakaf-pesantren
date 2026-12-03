import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import '../widgets/program_card.dart';
import 'about_screen.dart';
import 'assets_screen.dart';
import 'check_code_screen.dart';
import 'program_list_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int tab) onTab;
  const HomeScreen({super.key, required this.onTab});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Program>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<List<Program>> _fetch() async {
    final d = await Api.get('programs');
    return asList(d).map((e) => Program(e)).toList();
  }

  Future<void> _refresh() async {
    final app = context.read<AppState>();
    setState(() => _f = _fetch());
    try {
      await Future.wait<dynamic>([_f, app.loadInfo()]);
    } catch (_) {
      // Galat sudah ditampilkan oleh FutureView
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final stats = app.stats;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _header(app, stats)),
          if (app.infoError != null)
            SliverToBoxAdapter(
              child: Card(
                color: const Color(0xFFFFEBEE),
                margin: const EdgeInsets.all(16),
                child: ListTile(
                  leading: const Icon(Icons.warning_amber, color: Colors.red),
                  title: Text(app.infoError!),
                  trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: app.loadInfo),
                ),
              ),
            ),
          SliverToBoxAdapter(child: _menu(context)),
          if (app.categories.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionTitle('Kategori Wakaf')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: app.categories.map((c) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProgramListScreen(categoryId: toI(c['id']), title: '${c['nama']}'),
                        ),
                      ),
                      child: SizedBox(
                        width: 84,
                        child: Column(children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: kHijau.withAlpha(25),
                            child: Icon(ikonKategori(c['ikon'] as String?), color: kHijau),
                          ),
                          const SizedBox(height: 6),
                          Text('${c['nama']}',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11)),
                        ]),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: FutureView<List<Program>>(
              future: _f,
              onRetry: () => setState(() => _f = _fetch()),
              builder: (list) {
                if (list.isEmpty) return const EmptyView('Belum ada program wakaf yang aktif.');
                final unggulan = list.where((p) => p.unggulan).toList();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (unggulan.isNotEmpty) ...[
                    const SectionTitle('Program Unggulan'),
                    SizedBox(
                      height: 250,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(left: 16),
                        children: unggulan.map((p) => ProgramCardWide(p)).toList(),
                      ),
                    ),
                  ],
                  SectionTitle(
                    'Program Wakaf',
                    trailing: TextButton(onPressed: () => widget.onTab(1), child: const Text('Lihat semua')),
                  ),
                  ...list.take(6).map((p) => ProgramCard(p)),
                  const SizedBox(height: 24),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header(AppState app, Map<String, dynamic> stats) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 16, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kHijau, Color(0xFF13996A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.mosque, color: Colors.white, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.loggedIn ? 'Assalamu\'alaikum, ${app.user!.nama}' : 'Assalamu\'alaikum',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text(app.namaLembaga,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total wakaf terhimpun', style: TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 2),
            Text(rupiah(toD(stats['total_terkumpul'])),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kHijau)),
            const Divider(height: 20),
            Row(children: [
              _stat('Wakif', angka(toI(stats['jumlah_wakif']))),
              _stat('Program Aktif', angka(toI(stats['program_aktif']))),
              _stat('Disalurkan', rupiahSingkat(toD(stats['total_disalurkan']))),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      );

  Widget _menu(BuildContext context) {
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(children: [
                Icon(icon, color: kHijau),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
              ]),
            ),
          ),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(children: [
        item(Icons.volunteer_activism, 'Wakaf\nSekarang', () => widget.onTab(1)),
        item(Icons.search, 'Cek\nTransaksi',
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckCodeScreen()))),
        item(Icons.inventory_2_outlined, 'Aset\nWakaf',
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssetsScreen()))),
        item(Icons.info_outline, 'Tentang\nLembaga',
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()))),
      ]),
    );
  }
}
