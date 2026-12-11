import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

import 'alamat.dart';
import 'api.dart';
import 'model.dart';
import 'penyimpanan.dart';

enum TahapApp { memuat, hubungkanDesa, masuk, utama }

/// Keadaan global app: desa terhubung, sesi, tema.
class KeadaanApp extends ChangeNotifier {
  KeadaanApp(this.penyimpanan);

  final Penyimpanan penyimpanan;

  TahapApp tahap = TahapApp.memuat;
  String? alamatDesa;
  IdentitasDesa? identitas;
  SesiAkun? sesi;
  String tema = 'light'; // light | dark
  String? pesanAwal;

  /// Untuk tes/golden: klien pengganti (MockClient).
  KlienApi? apiPengganti;

  KlienApi get api =>
      apiPengganti ?? KlienApi(alamatDasar: alamatDesa!, token: _token);
  String? _token;

  bool get gelap => tema == 'dark';

  Future<void> mulai() async {
    tema = await penyimpanan.bacaTema() ?? 'light';
    alamatDesa = await penyimpanan.bacaAlamat();
    identitas = await penyimpanan.bacaIdentitas();
    _token = await penyimpanan.bacaToken();
    if (alamatDesa == null) {
      tahap = TahapApp.hubungkanDesa;
      notifyListeners();
      return;
    }
    if (_token == null) {
      tahap = TahapApp.masuk;
      notifyListeners();
      return;
    }
    try {
      sesi = await api.saya();
      identitas = sesi!.identitas;
      tahap = TahapApp.utama;
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await penyimpanan.hapusToken();
        _token = null;
        pesanAwal = 'Sesi berakhir. Silakan masuk lagi.';
      } else {
        pesanAwal = e.pesan;
      }
      tahap = TahapApp.masuk;
    }
    notifyListeners();
  }

  /// Hubungkan ke desa: validasi alamat, ambil identitas publik.
  Future<IdentitasDesa> hubungkan(String masukan) async {
    final hasil = normalisasiAlamatDesa(masukan);
    if (!hasil.berhasil) throw GalatApi(hasil.pesanGalat!);
    final klien = KlienApi(alamatDasar: hasil.alamat!);
    final id = await klien.identitas();
    alamatDesa = hasil.alamat;
    identitas = id;
    await penyimpanan.simpanDesa(alamatDesa!, id);
    tahap = TahapApp.masuk;
    notifyListeners();
    return id;
  }

  Future<void> masuk(String username, String password) async {
    final namaPerangkat = await _namaPerangkat();
    final hasil = await KlienApi(alamatDasar: alamatDesa!).login(
      username: username,
      password: password,
      namaPerangkat: namaPerangkat,
    );
    _token = hasil.token;
    if (_token != null) await penyimpanan.simpanToken(_token!);
    sesi = hasil;
    identitas = hasil.identitas;
    pesanAwal = null;
    tahap = TahapApp.utama;
    notifyListeners();
  }

  Future<String> _namaPerangkat() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final nama = '${info.brand} ${info.model}'.trim();
      return nama.isEmpty ? 'HP Android' : nama;
    } catch (_) {
      return 'HP Android';
    }
  }

  /// Keluar: cabut token di server, hapus token lokal.
  Future<void> keluar() async {
    try {
      await api.keluar();
    } catch (_) {
      // Token mungkin sudah dicabut panel; tetap keluar lokal.
    }
    await penyimpanan.hapusToken();
    _token = null;
    sesi = null;
    tahap = TahapApp.masuk;
    notifyListeners();
  }

  /// Sesi ditolak server (401) di tengah pemakaian.
  Future<void> sesiBerakhir() async {
    await penyimpanan.hapusToken();
    _token = null;
    sesi = null;
    pesanAwal = 'Sesi berakhir. Silakan masuk lagi.';
    tahap = TahapApp.masuk;
    notifyListeners();
  }

  Future<void> gantiDesa() async {
    try {
      await api.keluar();
    } catch (_) {}
    await penyimpanan.hapusDesa();
    alamatDesa = null;
    identitas = null;
    _token = null;
    sesi = null;
    tahap = TahapApp.hubungkanDesa;
    notifyListeners();
  }

  Future<void> aturTema(String baru) async {
    tema = baru;
    await penyimpanan.simpanTema(baru);
    notifyListeners();
    try {
      await api.gantiTema(baru);
    } catch (_) {
      // Tema lokal tetap berlaku; server menyusul saat koneksi pulih.
    }
  }
}
