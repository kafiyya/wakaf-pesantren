import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'check_code_screen.dart';
import 'donation_detail_screen.dart';
import 'login_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  Future<Map<String, dynamic>>? _f;
  bool? _lastLogged;

  void reload() {
    if (!mounted) return;
    setState(() => _f = _fetch(context.read<AppState>()));
  }

  Future<Map<String, dynamic>> _fetch(AppState app) async {
    if (app.loggedIn) {
      return Map<String, dynamic>.from(await Api.get('donations/mine'));
    }
    // Tamu: ambil transaksi berdasarkan kode yang tersimpan di perangkat
    final codes = await app.guestCodes();
    final items = <Map<String, dynamic>>[];
    for (final k in codes) {
      try {
        items.add(Map<String, dynamic>.from(await Api.get('donation', {'kode': k})));
      } on ApiException catch (e) {
        if (e.status != 404) rethrow;
      }
    }
    double total = 0;
    for (final i in items) {
      if (i['status'] == 'terverifikasi') total += toD(i['total_transfer']);
    }
    return {'total_wakaf': total, 'items': items};
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (_f == null || _lastLogged != app.loggedIn) {
      _lastLogged = app.loggedIn;
      _f = _fetch(app);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Wakaf'), actions: [
        IconButton(
          tooltip: 'Cek kode transaksi',
          icon: const Icon(Icons.search),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckCodeScreen())),
        ),
      ]),
      body: RefreshIndicator(
        onRefresh: () async {
          reload();
          try {
            await _f;
          } catch (_) {}
        },
        child: FutureView<Map<String, dynamic>>(
          future: _f!,
          onRetry: reload,
          builder: (d) {
            final items = asList(d['items']).map((e) => Donation(e)).toList();
            return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kHijau, Color(0xFF13996A)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Total wakaf Anda (terverifikasi)', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(rupiah(toD(d['total_wakaf'])),
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('${items.length} transaksi', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              if (!app.loggedIn)
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: ListTile(
                    leading: const Icon(Icons.login, color: kHijau),
                    title: const Text('Masuk agar riwayat tersimpan di akun'),
                    subtitle: const Text('Transaksi di perangkat ini akan otomatis dipindahkan ke akun Anda.'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                  ),
                ),
              if (items.isEmpty)
                const EmptyView('Belum ada riwayat wakaf.', icon: Icons.receipt_long_outlined)
              else
                ...items.map((x) => Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      child: ListTile(
                        onTap: () async {
                          await Navigator.push(
                              context, MaterialPageRoute(builder: (_) => DonationDetailScreen(kode: x.kode)));
                          reload();
                        },
                        title: Text(x.program, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const SizedBox(height: 2),
                          Text('${x.kode} . ${tanggal(x.createdAt)}', style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          StatusChip(x.status),
                        ]),
                        trailing: Text(rupiahSingkat(x.totalTransfer),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: kHijau)),
                      ),
                    )),
            ]);
          },
        ),
      ),
    );
  }
}
