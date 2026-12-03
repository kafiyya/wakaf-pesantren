import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../assets_screen.dart';
import 'admin_asset_form.dart';
import 'admin_donations_screen.dart';
import 'admin_master_screens.dart';
import 'admin_programs_screen.dart';
import 'admin_report_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<Map<String, dynamic>> _f;

  @override
  void initState() {
    super.initState();
    _f = _fetch();
  }

  Future<Map<String, dynamic>> _fetch() async => Map<String, dynamic>.from(await Api.get('admin/dashboard'));

  void _reload() => setState(() => _f = _fetch());

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    _reload();
    context.read<AppState>().loadInfo();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel Nazhir'), actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))]),
      body: FutureView<Map<String, dynamic>>(
        future: _f,
        onRetry: _reload,
        builder: (d) => RefreshIndicator(
          onRefresh: () async {
            _reload();
            try {
              await _f;
            } catch (_) {}
          },
          child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            _summary(d),
            if (toI(d['menunggu_verifikasi']) > 0)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                color: const Color(0xFFE3F2FD),
                child: ListTile(
                  leading: const Icon(Icons.notification_important, color: Color(0xFF1E88E5)),
                  title: Text('${toI(d['menunggu_verifikasi'])} transaksi menunggu verifikasi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(const AdminDonationsScreen(initialStatus: 'menunggu_verifikasi')),
                ),
              ),
            const SectionTitle('Menu Pengelolaan'),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              childAspectRatio: 1.05,
              children: [
                _menu(Icons.fact_check, 'Verifikasi', () => _open(const AdminDonationsScreen(initialStatus: 'menunggu_verifikasi')),
                    badge: toI(d['menunggu_verifikasi'])),
                _menu(Icons.receipt_long, 'Transaksi', () => _open(const AdminDonationsScreen())),
                _menu(Icons.add_card, 'Catat Manual', () => _open(const ManualDonationScreen())),
                _menu(Icons.volunteer_activism, 'Program', () => _open(const AdminProgramsScreen())),
                _menu(Icons.inventory_2, 'Aset Wakaf', () => _open(AssetsScreen(onEdit: (a) => editAsset(context, a)))),
                _menu(Icons.summarize, 'Laporan', () => _open(const AdminReportScreen())),
                _menu(Icons.account_balance, 'Rekening', () => _open(const AdminBanksScreen())),
                _menu(Icons.category, 'Kategori', () => _open(const AdminCategoriesScreen())),
                _menu(Icons.people, 'Pengguna', () => _open(const AdminUsersScreen())),
                _menu(Icons.settings, 'Pengaturan', () => _open(const AdminSettingsScreen())),
              ],
            ),
            const SectionTitle('Penerimaan 6 Bulan Terakhir'),
            _chart(asList(d['bulanan'])),
            const SectionTitle('Program Teratas'),
            ...asList(d['program_teratas']).map((e) {
              final p = Program(e);
              return ListTile(
                title: Text(p.judul, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: ProgressLine(p.persen)),
                trailing: Text(rupiahSingkat(p.terkumpul), style: const TextStyle(fontWeight: FontWeight.bold)),
              );
            }),
          ]),
        ),
      ),
    );
  }

  Widget _summary(Map<String, dynamic> d) {
    Widget tile(String label, String value, IconData icon, Color color) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: color),
                const SizedBox(height: 6),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kHijau, Color(0xFF13996A)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total wakaf terverifikasi', style: TextStyle(color: Colors.white70)),
            Text(rupiah(toD(d['total_terkumpul'])),
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Bulan ini: ${rupiah(toD(d['bulan_ini']))}', style: const TextStyle(color: Colors.white)),
          ]),
        ),
        Row(children: [
          tile('Wakif', angka(toI(d['jumlah_wakif'])), Icons.people_outline, kHijau),
          tile('Transaksi', angka(toI(d['transaksi_terverifikasi'])), Icons.receipt_outlined, kHijau),
          tile('Belum bayar', angka(toI(d['menunggu_pembayaran'])), Icons.schedule, const Color(0xFFE08A00)),
        ]),
        Row(children: [
          tile('Disalurkan', rupiahSingkat(toD(d['total_disalurkan'])), Icons.local_shipping_outlined, kEmas),
          tile('Nilai aset', rupiahSingkat(toD(d['nilai_aset'])), Icons.inventory_2_outlined, kEmas),
          tile('Program aktif', angka(toI(d['program_aktif'])), Icons.campaign_outlined, kEmas),
        ]),
      ]),
    );
  }

  Widget _menu(IconData icon, String label, VoidCallback onTap, {int badge = 0}) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            child: Icon(icon, color: kHijau, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _chart(List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const SizedBox.shrink();
    final max = data.map((e) => toD(e['total'])).fold<double>(0, (a, b) => b > a ? b : a);
    const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: SizedBox(
          height: 170,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.map((e) {
              final v = toD(e['total']);
              final h = max <= 0 ? 0.0 : (v / max) * 110;
              final m = int.tryParse('${e['bulan']}'.split('-').last) ?? 1;
              return Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(v > 0 ? rupiahSingkat(v).replaceFirst('Rp ', '') : '0', style: const TextStyle(fontSize: 9)),
                  const SizedBox(height: 4),
                  Container(
                    height: h < 2 ? 2 : h,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: kHijau, borderRadius: BorderRadius.circular(6)),
                  ),
                  const SizedBox(height: 6),
                  Text(bulan[(m - 1).clamp(0, 11).toInt()], style: const TextStyle(fontSize: 11)),
                ]),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
