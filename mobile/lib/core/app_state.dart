import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'format.dart';
import 'models.dart';

/// State global: sesi login, info lembaga, rekening, dan kategori.
class AppState extends ChangeNotifier {
  static const _kToken = 'auth_token';
  static const _kGuestCodes = 'guest_codes';

  AppUser? user;
  Map<String, dynamic> settings = {};
  List<Map<String, dynamic>> banks = [];
  List<Map<String, dynamic>> categories = [];
  Map<String, dynamic> stats = {};
  bool infoLoaded = false;
  String? infoError;

  bool get loggedIn => user != null;
  bool get isAdmin => user?.isAdmin ?? false;
  String get namaLembaga => '${settings['nama_lembaga'] ?? 'Wakaf Pesantren'}';
  double get minimalWakaf => toD(settings['minimal_wakaf'] ?? 10000);

  Future<void> init() async {
    Api.onUnauthorized = () {
      if (user != null) _clearSession();
    };
    final prefs = await SharedPreferences.getInstance();
    Api.token = prefs.getString(_kToken);
    if (Api.token != null) {
      try {
        user = AppUser.fromJson(Map<String, dynamic>.from(await Api.get('auth/me')));
      } on ApiException catch (e) {
        if (e.status == 401) {
          await _clearSession();
        }
      }
    }
    await loadInfo();
  }

  Future<void> loadInfo() async {
    try {
      final d = Map<String, dynamic>.from(await Api.get('info'));
      settings = Map<String, dynamic>.from(d['settings'] ?? {});
      banks = asList(d['banks']);
      categories = asList(d['categories']);
      stats = Map<String, dynamic>.from(d['stats'] ?? {});
      infoLoaded = true;
      infoError = null;
    } on ApiException catch (e) {
      infoError = e.message;
    }
    notifyListeners();
  }

  Future<void> _saveToken(String token) async {
    Api.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
  }

  Future<void> _clearSession() async {
    Api.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final d = Map<String, dynamic>.from(await Api.post('auth/login', {'email': email, 'password': password}));
    await _saveToken('${d['token']}');
    user = AppUser.fromJson(Map<String, dynamic>.from(d['user']));
    await _claimGuestCodes();
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> data) async {
    final d = Map<String, dynamic>.from(await Api.post('auth/register', data));
    await _saveToken('${d['token']}');
    user = AppUser.fromJson(Map<String, dynamic>.from(d['user']));
    await _claimGuestCodes();
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await Api.post('auth/logout');
    } catch (_) {}
    await _clearSession();
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    user = AppUser.fromJson(Map<String, dynamic>.from(await Api.post('auth/profile', data)));
    notifyListeners();
  }

  // ---------- Kode transaksi tamu (tanpa login) ----------

  Future<List<String>> guestCodes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kGuestCodes) ?? [];
  }

  Future<void> addGuestCode(String kode) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kGuestCodes) ?? [];
    if (!list.contains(kode)) list.insert(0, kode);
    await prefs.setStringList(_kGuestCodes, list.take(50).toList());
  }

  Future<void> _claimGuestCodes() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kGuestCodes) ?? [];
    final sisa = <String>[];
    for (final k in list) {
      try {
        await Api.post('donations/claim', {'kode': k});
      } catch (_) {
        sisa.add(k);
      }
    }
    await prefs.setStringList(_kGuestCodes, sisa);
  }
}
