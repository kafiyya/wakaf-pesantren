import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'donation_detail_screen.dart';

class CheckCodeScreen extends StatefulWidget {
  const CheckCodeScreen({super.key});
  @override
  State<CheckCodeScreen> createState() => _CheckCodeScreenState();
}

class _CheckCodeScreenState extends State<CheckCodeScreen> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go() {
    final k = _c.text.trim().toUpperCase();
    if (k.length < 6) {
      showMsg(context, 'Masukkan kode transaksi yang valid.', error: true);
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => DonationDetailScreen(kode: k)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cek Transaksi Wakaf')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.manage_search, size: 72, color: kHijau),
        const SizedBox(height: 12),
        const Text(
          'Masukkan kode transaksi (diawali WKF) untuk melihat status, mengunggah bukti transfer, atau mengunduh sertifikat wakaf.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _c,
          textCapitalization: TextCapitalization.characters,
          decoration: deco('Kode transaksi', hint: 'WKF261123ABCDE', prefix: const Icon(Icons.confirmation_number_outlined)),
          onSubmitted: (_) => _go(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _go,
          child: const Text('Cek Status'),
        ),
      ]),
    );
  }
}
