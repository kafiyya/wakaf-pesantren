import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakaf_pesantren/core/format.dart';
import 'package:wakaf_pesantren/services/pdf_service.dart';

void main() {
  test('terbilang', () {
    expect(terbilang(0), 'nol');
    expect(terbilang(11), 'sebelas');
    expect(terbilang(115), 'seratus lima belas');
    expect(terbilang(1000), 'seribu');
    expect(terbilang(250000), 'dua ratus lima puluh ribu');
    expect(terbilang(1500000), 'satu juta lima ratus ribu');
  });

  test('parse dan format rupiah', () {
    expect(parseRupiah('1.250.000'), 1250000);
    expect(parseRupiah('Rp 50.000'), 50000);
    final f = RupiahInputFormatter();
    final r = f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '1500000'));
    expect(r.text, '1.500.000');
  });
}
