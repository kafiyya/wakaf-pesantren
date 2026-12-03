import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../screens/program_detail_screen.dart';
import 'common.dart';

void openProgram(BuildContext context, Program p) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => ProgramDetailScreen(programId: p.id)));
}

/// Kartu program untuk daftar vertikal.
class ProgramCard extends StatelessWidget {
  final Program p;
  final VoidCallback? onTap;
  const ProgramCard(this.p, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => openProgram(context, p),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: NetImage(p.gambar, width: 96, height: 96)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (p.kategori != null)
                  Text(p.kategori!, style: const TextStyle(fontSize: 11, color: kHijau, fontWeight: FontWeight.w600)),
                Text(p.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ProgressLine(p.persen),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Text(rupiahSingkat(p.terkumpul),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: kHijau, fontSize: 13)),
                  ),
                  Text(
                    p.sisaHari != null ? '${p.sisaHari} hari lagi' : '${p.jumlahWakif} wakif',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ]),
                if (p.status != 'aktif')
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Status: ${statusProgramLabel[p.status] ?? p.status}',
                        style: const TextStyle(fontSize: 11, color: Colors.orange)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Kartu program unggulan untuk daftar horizontal.
class ProgramCardWide extends StatelessWidget {
  final Program p;
  const ProgramCardWide(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 270,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(right: 12, bottom: 4),
        child: InkWell(
          onTap: () => openProgram(context, p),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            NetImage(p.gambar, height: 130, width: double.infinity),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ProgressLine(p.persen),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Text(rupiahSingkat(p.terkumpul),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: kHijau)),
                  ),
                  Text('${p.persen.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
