import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showMsg(context, 'Tidak dapat membuka tautan.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    String v(String k) => '${s[k] ?? ''}';
    final wa = v('whatsapp').replaceAll(RegExp(r'[^0-9]'), '');
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Lembaga')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Icon(Icons.mosque, size: 72, color: kHijau),
        const SizedBox(height: 8),
        Text(app.namaLembaga, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        if (v('nama_nazhir').isNotEmpty) Text(v('nama_nazhir'), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        if (v('tentang').isNotEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(v('tentang'), style: const TextStyle(height: 1.5)))),
        Card(
          child: Column(children: [
            if (v('alamat').isNotEmpty) ListTile(leading: const Icon(Icons.place_outlined), title: Text(v('alamat'))),
            if (v('telepon').isNotEmpty)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(v('telepon')),
                onTap: () => _open(context, 'tel:${v('telepon')}'),
              ),
            if (wa.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: Text('WhatsApp +$wa'),
                onTap: () => _open(context, 'https://wa.me/$wa'),
              ),
            if (v('email').isNotEmpty)
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(v('email')),
                onTap: () => _open(context, 'mailto:${v('email')}'),
              ),
            if (v('no_bwi').isNotEmpty)
              ListTile(leading: const Icon(Icons.verified_outlined), title: Text('No. Pendaftaran Nazhir: ${v('no_bwi')}')),
          ]),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tentang Wakaf', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text(
                'Wakaf adalah perbuatan hukum wakif untuk memisahkan dan/atau menyerahkan sebagian harta benda miliknya '
                'untuk dimanfaatkan selamanya atau untuk jangka waktu tertentu sesuai dengan kepentingannya guna keperluan '
                'ibadah dan/atau kesejahteraan umum menurut syariah (UU No. 41 Tahun 2004 tentang Wakaf). '
                'Harta pokok wakaf dijaga, sedangkan manfaatnya disalurkan sebagai amal jariyah.',
                style: TextStyle(height: 1.5),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
