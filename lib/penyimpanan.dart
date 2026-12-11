import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'model.dart';

/// Penyimpanan lokal: token di Keystore (secure storage), alamat +
/// identitas + tema di preferensi biasa. Token tidak ikut backup
/// Android (allowBackup dimatikan di manifest).
abstract class Penyimpanan {
  Future<String?> bacaAlamat();
  Future<IdentitasDesa?> bacaIdentitas();
  Future<void> simpanDesa(String alamat, IdentitasDesa identitas);
  Future<String?> bacaToken();
  Future<void> simpanToken(String token);
  Future<void> hapusToken();
  Future<void> hapusDesa();
  Future<String?> bacaTema();
  Future<void> simpanTema(String tema);
}

class PenyimpananPerangkat implements Penyimpanan {
  PenyimpananPerangkat({FlutterSecureStorage? aman})
      : _aman = aman ?? const FlutterSecureStorage();

  final FlutterSecureStorage _aman;
  static const _kunciToken = 'token_api';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<String?> bacaAlamat() async => (await _prefs).getString('alamat_desa');

  @override
  Future<IdentitasDesa?> bacaIdentitas() async {
    final teks = (await _prefs).getString('identitas_desa');
    if (teks == null) return null;
    try {
      return IdentitasDesa.dariJson(
          (jsonDecode(teks) as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> simpanDesa(String alamat, IdentitasDesa identitas) async {
    final prefs = await _prefs;
    await prefs.setString('alamat_desa', alamat);
    await prefs.setString('identitas_desa', jsonEncode(identitas.keJson()));
  }

  @override
  Future<String?> bacaToken() => _aman.read(key: _kunciToken);

  @override
  Future<void> simpanToken(String token) =>
      _aman.write(key: _kunciToken, value: token);

  @override
  Future<void> hapusToken() => _aman.delete(key: _kunciToken);

  @override
  Future<void> hapusDesa() async {
    final prefs = await _prefs;
    await prefs.remove('alamat_desa');
    await prefs.remove('identitas_desa');
    await hapusToken();
  }

  @override
  Future<String?> bacaTema() async => (await _prefs).getString('tema');

  @override
  Future<void> simpanTema(String tema) async =>
      (await _prefs).setString('tema', tema);
}

/// Untuk tes widget/unit tanpa platform channel.
class PenyimpananMemori implements Penyimpanan {
  String? alamat;
  IdentitasDesa? identitas;
  String? token;
  String? tema;

  @override
  Future<String?> bacaAlamat() async => alamat;
  @override
  Future<IdentitasDesa?> bacaIdentitas() async => identitas;
  @override
  Future<void> simpanDesa(String a, IdentitasDesa i) async {
    alamat = a;
    identitas = i;
  }

  @override
  Future<String?> bacaToken() async => token;
  @override
  Future<void> simpanToken(String t) async => token = t;
  @override
  Future<void> hapusToken() async => token = null;
  @override
  Future<void> hapusDesa() async {
    alamat = null;
    identitas = null;
    token = null;
  }

  @override
  Future<String?> bacaTema() async => tema;
  @override
  Future<void> simpanTema(String t) async => tema = t;
}
