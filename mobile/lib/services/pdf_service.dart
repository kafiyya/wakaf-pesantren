import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/format.dart';
import '../core/models.dart';

const _hijau = PdfColor.fromInt(0xFF0B7A4B);
const _emas = PdfColor.fromInt(0xFFC9A227);

class PdfService {
  /// Sertifikat (tanda terima) wakaf untuk transaksi terverifikasi.
  static Future<void> sertifikat(Donation d, Map<String, dynamic> s, {bool share = false}) async {
    final lembaga = '${s['nama_lembaga'] ?? ''}';
    final nazhir = '${s['nama_nazhir'] ?? lembaga}';
    final doc = pw.Document(title: 'Sertifikat Wakaf ${d.kode}', author: lembaga);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      build: (ctx) => pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _hijau, width: 4)),
        padding: const pw.EdgeInsets.all(6),
        child: pw.Container(
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _emas, width: 1.5)),
          padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 22),
          child: pw.Column(children: [
            pw.Text(lembaga.toUpperCase(), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _hijau)),
            if (s['alamat'] != null) pw.Text('${s['alamat']}', style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 14),
            pw.Text('SERTIFIKAT WAKAF',
                style: pw.TextStyle(fontSize: 30, fontWeight: pw.FontWeight.bold, color: _hijau, letterSpacing: 3)),
            pw.Text('Nomor: ${d.kode}', style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 10),
            pw.Text('Bismillahirrahmanirrahim', style: pw.TextStyle(fontSize: 12, fontStyle: pw.FontStyle.italic)),
            pw.SizedBox(height: 10),
            pw.Text('Diberikan kepada', style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 4),
            pw.Text(d.namaWakif, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            if (d.atasNama != null && d.atasNama!.isNotEmpty)
              pw.Text('Diniatkan atas nama: ${d.atasNama}', style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 10),
            pw.Text(
              'atas wakaf yang telah diserahkan sebesar ${rupiah(d.totalTransfer)} '
              '(${terbilang(d.totalTransfer.round())} rupiah) untuk program "${d.program}". '
              'Semoga Allah SWT menerima amal jariyah ini dan menjadikannya pahala yang terus mengalir.',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 11, lineSpacing: 3),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              '"Kamu sekali-kali tidak sampai kepada kebajikan (yang sempurna), sebelum kamu menafkahkan sebagian harta yang kamu cintai." (QS. Ali Imran: 92)',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700),
            ),
            pw.Spacer(),
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Expanded(
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('Tanggal diterima: ${tanggal(d.verifiedAt ?? d.createdAt)}', style: const pw.TextStyle(fontSize: 9)),
                  if ('${s['no_bwi'] ?? ''}'.isNotEmpty)
                    pw.Text('No. Pendaftaran Nazhir: ${s['no_bwi']}', style: const pw.TextStyle(fontSize: 9)),
                  pw.SizedBox(height: 4),
                  pw.SizedBox(
                    width: 330,
                    child: pw.Text(
                      'Dokumen ini adalah bukti penerimaan wakaf yang diterbitkan oleh nazhir. Untuk wakaf uang, '
                      'Sertifikat Wakaf Uang resmi diterbitkan oleh LKS-PWU sesuai ketentuan perundang-undangan.',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                    ),
                  ),
                ]),
              ),
              pw.Column(children: [
                pw.Text('Nazhir,', style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 40),
                pw.Container(width: 200, height: 0.8, color: PdfColors.black),
                pw.SizedBox(height: 3),
                pw.Text(nazhir, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ]),
            ]),
          ]),
        ),
      ),
    ));
    await _output(await doc.save(), 'Sertifikat_Wakaf_${d.kode}.pdf', share);
  }

  /// Laporan penerimaan dan penyaluran wakaf untuk periode tertentu.
  static Future<void> laporan(Map<String, dynamic> r, Map<String, dynamic> s, {bool share = false}) async {
    final lembaga = '${s['nama_lembaga'] ?? ''}';
    final items = asList(r['items']).map((e) => Donation(e)).toList();
    final perProgram = asList(r['per_program']);
    final salur = asList(r['penyaluran']);
    final doc = pw.Document(title: 'Laporan Wakaf', author: lembaga);
    final head = pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9);
    const cell = pw.TextStyle(fontSize: 8.5);
    final headDeco = pw.BoxDecoration(color: _hijau);

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(lembaga, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _hijau)),
        pw.Text('Laporan Penerimaan dan Penyaluran Wakaf', style: const pw.TextStyle(fontSize: 11)),
        pw.Text('Periode ${tanggal(r['dari'])} s.d. ${tanggal(r['sampai'])}', style: const pw.TextStyle(fontSize: 9)),
        pw.Divider(color: _hijau),
      ]),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}', style: const pw.TextStyle(fontSize: 8)),
      ),
      build: (c) => [
        pw.Row(children: [
          _box('Total Penerimaan', rupiah(toD(r['total_penerimaan']))),
          pw.SizedBox(width: 8),
          _box('Jumlah Transaksi', angka(toI(r['jumlah_transaksi']))),
          pw.SizedBox(width: 8),
          _box('Total Penyaluran', rupiah(toD(r['total_penyaluran']))),
        ]),
        pw.SizedBox(height: 14),
        pw.Text('Rekapitulasi per Program', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Program', 'Transaksi', 'Total'],
          data: perProgram.map((p) => ['${p['program']}', angka(toI(p['transaksi'])), rupiah(toD(p['total']))]).toList(),
          headerStyle: head,
          headerDecoration: headDeco,
          cellStyle: cell,
          cellAlignments: {1: pw.Alignment.center, 2: pw.Alignment.centerRight},
        ),
        pw.SizedBox(height: 14),
        pw.Text('Rincian Penerimaan', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['No', 'Tanggal', 'Kode', 'Wakif', 'Program', 'Jumlah'],
          data: [
            for (var i = 0; i < items.length; i++)
              [
                '${i + 1}',
                tanggal(items[i].verifiedAt ?? items[i].createdAt),
                items[i].kode,
                items[i].anonim ? 'Hamba Allah' : items[i].namaWakif,
                items[i].program,
                rupiah(items[i].totalTransfer),
              ],
          ],
          headerStyle: head,
          headerDecoration: headDeco,
          cellStyle: cell,
          cellAlignments: {0: pw.Alignment.center, 5: pw.Alignment.centerRight},
        ),
        if (salur.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          pw.Text('Rincian Penyaluran / Pemanfaatan', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Tanggal', 'Program', 'Keterangan', 'Jumlah'],
            data: salur
                .map((x) => [tanggal(x['tanggal']), '${x['program']}', '${x['judul']}', rupiah(toD(x['dana_disalurkan']))])
                .toList(),
            headerStyle: head,
            headerDecoration: headDeco,
            cellStyle: cell,
            cellAlignments: {3: pw.Alignment.centerRight},
          ),
        ],
        pw.SizedBox(height: 30),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(children: [
            pw.Text('Dicetak ${tanggal(DateTime.now().toIso8601String())}', style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 40),
            pw.Text('${s['nama_nazhir'] ?? lembaga}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
      ],
    ));
    await _output(await doc.save(), 'Laporan_Wakaf_${r['dari']}_${r['sampai']}.pdf', share);
  }

  static pw.Widget _box(String label, String value) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _hijau), borderRadius: pw.BorderRadius.circular(4)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
      );

  static Future<void> _output(Uint8List bytes, String name, bool share) async {
    if (share) {
      await Printing.sharePdf(bytes: bytes, filename: name);
    } else {
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
    }
  }
}

/// Konversi angka ke kata dalam bahasa Indonesia.
String terbilang(int n) {
  const s = ['', 'satu', 'dua', 'tiga', 'empat', 'lima', 'enam', 'tujuh', 'delapan', 'sembilan', 'sepuluh', 'sebelas'];
  String t(int x) {
    if (x < 12) return s[x];
    if (x < 20) return '${t(x - 10)} belas';
    if (x < 100) return '${t(x ~/ 10)} puluh ${t(x % 10)}';
    if (x < 200) return 'seratus ${t(x - 100)}';
    if (x < 1000) return '${t(x ~/ 100)} ratus ${t(x % 100)}';
    if (x < 2000) return 'seribu ${t(x - 1000)}';
    if (x < 1000000) return '${t(x ~/ 1000)} ribu ${t(x % 1000)}';
    if (x < 1000000000) return '${t(x ~/ 1000000)} juta ${t(x % 1000000)}';
    if (x < 1000000000000) return '${t(x ~/ 1000000000)} miliar ${t(x % 1000000000)}';
    return '${t(x ~/ 1000000000000)} triliun ${t(x % 1000000000000)}';
  }

  if (n == 0) return 'nol';
  return t(n).replaceAll(RegExp(r'\s+'), ' ').trim();
}
