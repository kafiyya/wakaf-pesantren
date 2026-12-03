import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _num = NumberFormat.decimalPattern('id_ID');

String rupiah(num? v) => _rp.format(v ?? 0);
String angka(num? v) => _num.format(v ?? 0);

/// Ringkas: Rp 1,5 M / Rp 250 jt / Rp 75 rb
String rupiahSingkat(num? v) {
  final x = (v ?? 0).toDouble();
  String f(double d) => d.toStringAsFixed(d >= 100 || d == d.roundToDouble() ? 0 : 1).replaceAll('.', ',');
  if (x >= 1e12) return 'Rp ${f(x / 1e12)} T';
  if (x >= 1e9) return 'Rp ${f(x / 1e9)} M';
  if (x >= 1e6) return 'Rp ${f(x / 1e6)} jt';
  if (x >= 1e3) return 'Rp ${f(x / 1e3)} rb';
  return rupiah(x);
}

DateTime? parseDate(dynamic s) => s == null ? null : DateTime.tryParse('$s');

String tanggal(dynamic s, {bool jam = false}) {
  final d = parseDate(s);
  if (d == null) return '-';
  return DateFormat(jam ? 'd MMM yyyy, HH:mm' : 'd MMMM yyyy', 'id_ID').format(d);
}

String tglIso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

double toD(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

int toI(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

/// Ambil angka murni dari teks berformat "1.250.000".
int parseRupiah(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Format otomatis pemisah ribuan saat mengetik nominal.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final trimmed = digits.length > 13 ? digits.substring(0, 13) : digits;
    final text = _num.format(int.parse(trimmed));
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class StatusInfo {
  final String label;
  final Color color;
  final IconData icon;
  const StatusInfo(this.label, this.color, this.icon);
}

StatusInfo statusWakaf(String? s) {
  switch (s) {
    case 'menunggu_pembayaran':
      return const StatusInfo('Menunggu Pembayaran', Color(0xFFE08A00), Icons.schedule);
    case 'menunggu_verifikasi':
      return const StatusInfo('Menunggu Verifikasi', Color(0xFF1E88E5), Icons.hourglass_top);
    case 'terverifikasi':
      return const StatusInfo('Terverifikasi', Color(0xFF2E7D32), Icons.verified);
    case 'ditolak':
      return const StatusInfo('Ditolak', Color(0xFFC62828), Icons.cancel);
    default:
      return const StatusInfo('-', Colors.grey, Icons.help_outline);
  }
}

const jenisAsetLabel = {
  'tanah': 'Tanah',
  'bangunan': 'Bangunan',
  'kendaraan': 'Kendaraan',
  'peralatan': 'Peralatan',
  'uang': 'Uang',
  'lainnya': 'Lainnya',
};

const statusAsetLabel = {
  'dalam_proses': 'Dalam Proses',
  'digunakan': 'Digunakan',
  'produktif': 'Produktif',
  'lainnya': 'Lainnya',
};

const statusProgramLabel = {'draft': 'Draft', 'aktif': 'Aktif', 'selesai': 'Selesai'};

IconData ikonKategori(String? nama) {
  switch (nama) {
    case 'payments':
      return Icons.payments_outlined;
    case 'apartment':
      return Icons.apartment;
    case 'landscape':
      return Icons.landscape_outlined;
    case 'menu_book':
      return Icons.menu_book_outlined;
    case 'water_drop':
      return Icons.water_drop_outlined;
    case 'storefront':
      return Icons.storefront_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'mosque':
      return Icons.account_balance_outlined;
    case 'health':
      return Icons.local_hospital_outlined;
    default:
      return Icons.volunteer_activism_outlined;
  }
}

const ikonKategoriPilihan = [
  'payments',
  'apartment',
  'landscape',
  'menu_book',
  'water_drop',
  'storefront',
  'school',
  'mosque',
  'health',
  'lainnya',
];
