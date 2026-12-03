import 'format.dart';

class AppUser {
  final int id;
  final String nama;
  final String email;
  final String? noHp;
  final String? alamat;
  final String role;
  AppUser.fromJson(Map<String, dynamic> j)
      : id = toI(j['id']),
        nama = '${j['nama'] ?? ''}',
        email = '${j['email'] ?? ''}',
        noHp = j['no_hp'] as String?,
        alamat = j['alamat'] as String?,
        role = '${j['role'] ?? 'wakif'}';
  bool get isAdmin => role == 'admin';
}

class Program {
  final Map<String, dynamic> raw;
  Program(this.raw);
  int get id => toI(raw['id']);
  int? get categoryId => raw['category_id'] == null ? null : toI(raw['category_id']);
  String get judul => '${raw['judul'] ?? ''}';
  String get ringkasan => '${raw['ringkasan'] ?? ''}';
  String get deskripsi => '${raw['deskripsi'] ?? ''}';
  String? get gambar => raw['gambar'] as String?;
  String? get kategori => raw['kategori'] as String?;
  String? get lokasi => raw['lokasi'] as String?;
  String get status => '${raw['status'] ?? 'aktif'}';
  bool get unggulan => raw['unggulan'] == true;
  double get target => toD(raw['target_dana']);
  double get terkumpul => toD(raw['terkumpul']);
  double get disalurkan => toD(raw['disalurkan']);
  int get jumlahWakif => toI(raw['jumlah_wakif']);
  double get persen => toD(raw['persen']);
  int? get sisaHari => raw['sisa_hari'] == null ? null : toI(raw['sisa_hari']);
  String? get tanggalMulai => raw['tanggal_mulai'] as String?;
  String? get tanggalSelesai => raw['tanggal_selesai'] as String?;
  List<Map<String, dynamic>> get updates => _list(raw['updates']);
  List<Map<String, dynamic>> get wakifTerbaru => _list(raw['wakif_terbaru']);
}

class Donation {
  final Map<String, dynamic> raw;
  Donation(this.raw);
  int get id => toI(raw['id']);
  String get kode => '${raw['kode'] ?? ''}';
  int get programId => toI(raw['program_id']);
  String get program => '${raw['program'] ?? ''}';
  String? get kategori => raw['kategori'] as String?;
  String get namaWakif => '${raw['nama_wakif'] ?? ''}';
  String? get email => raw['email'] as String?;
  String? get noHp => raw['no_hp'] as String?;
  String? get atasNama => raw['atas_nama'] as String?;
  String? get doa => raw['doa'] as String?;
  bool get anonim => raw['anonim'] == true;
  double get nominal => toD(raw['nominal']);
  int get kodeUnik => toI(raw['kode_unik']);
  double get totalTransfer => toD(raw['total_transfer']);
  String? get namaBank => raw['nama_bank'] as String?;
  String? get noRekening => raw['no_rekening'] as String?;
  String? get rekeningAtasNama => raw['rekening_atas_nama'] as String?;
  String? get bukti => raw['bukti_transfer'] as String?;
  String get status => '${raw['status'] ?? ''}';
  String? get catatanAdmin => raw['catatan_admin'] as String?;
  String? get verifiedAt => raw['verified_at'] as String?;
  String? get diverifikasiOleh => raw['diverifikasi_oleh'] as String?;
  String get createdAt => '${raw['created_at'] ?? ''}';
  bool get terverifikasi => status == 'terverifikasi';
}

List<Map<String, dynamic>> _list(dynamic v) {
  if (v is List) return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  return [];
}

List<Map<String, dynamic>> asList(dynamic v) => _list(v);
