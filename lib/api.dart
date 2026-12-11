import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'model.dart';
import 'model_kependudukan.dart';

/// Galat API dengan pesan bahasa manusia dari server (kontrak §3).
class GalatApi implements Exception {
  const GalatApi(this.pesan, {this.kode, this.status, this.errors});

  final String pesan;
  final String? kode;
  final int? status;
  final Map<String, List<String>>? errors;

  bool get tokenTidakBerlaku => status == 401;
  bool get butuhKonfirmasiSandi =>
      status == 428 || kode == 'konfirmasi_sandi_dibutuhkan';

  String? galatKolom(String kolom) => errors?[kolom]?.firstOrNull;

  @override
  String toString() => pesan;
}

/// Klien API /api/v1 satu desa. Amplop {data, pesan} dan error
/// {pesan, kode, errors} mengikuti kontrak §3.
class KlienApi {
  KlienApi({
    required this.alamatDasar,
    this.token,
    http.Client? klien,
    this.versiApp = '0.1.0',
  }) : _klien = klien ?? http.Client();

  final String alamatDasar;
  final String? token;
  final String versiApp;
  final http.Client _klien;

  static const _batasWaktu = Duration(seconds: 30);

  Uri _uri(String path) => Uri.parse('$alamatDasar/api/v1$path');

  Map<String, String> get _header => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'X-AwanDesa-App': versiApp,
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _mentah(Future<http.Response> Function() aksi) async {
    try {
      return await aksi().timeout(_batasWaktu);
    } on TimeoutException {
      throw const GalatApi(
        'Koneksi ke server desa terlalu lama. Periksa internet lalu coba lagi.',
      );
    } on GalatApi {
      rethrow;
    } catch (_) {
      throw const GalatApi(
        'Tidak bisa terhubung ke server desa. Periksa alamat dan internet Anda.',
      );
    }
  }

  /// Kirim dan kembalikan amplop utuh {data, meta?, pesan?}.
  Future<Map<String, dynamic>> kirimAmplop(
    Future<http.Response> Function() aksi,
  ) async {
    final respons = await _mentah(aksi);
    dynamic isi;
    try {
      isi = respons.body.isEmpty ? null : jsonDecode(respons.body);
    } catch (_) {
      isi = null;
    }
    if (respons.statusCode >= 200 && respons.statusCode < 300) {
      if (isi is Map) return isi.cast<String, dynamic>();
      return {'data': isi};
    }
    if (isi is Map) {
      final errors = (isi['errors'] as Map?)?.map(
        (k, v) =>
            MapEntry('$k', (v as List? ?? const []).map((e) => '$e').toList()),
      );
      throw GalatApi(
        isi['pesan'] as String? ?? 'Permintaan gagal (${respons.statusCode}).',
        kode: isi['kode'] as String?,
        status: respons.statusCode,
        errors: errors,
      );
    }
    throw GalatApi(
      respons.statusCode == 404
          ? 'Alamat ini tidak punya API AwanDesa. Pastikan webapp desa '
                'sudah diperbarui ke versi yang mendukung aplikasi HP.'
          : 'Server desa menjawab tidak wajar (${respons.statusCode}). Coba lagi nanti.',
      status: respons.statusCode,
    );
  }

  Future<dynamic> _kirim(Future<http.Response> Function() aksi) async {
    final amplop = await kirimAmplop(aksi);
    return amplop['data'];
  }

  String _query(Map<String, String?> parameter) {
    final isi = parameter.entries
        .where((e) => e.value != null && e.value!.isNotEmpty)
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value!)}',
        )
        .join('&');
    return isi.isEmpty ? '' : '?$isi';
  }

  Future<dynamic> get(String path, [Map<String, String?>? parameter]) => _kirim(
    () => _klien.get(
      _uri('$path${_query(parameter ?? const {})}'),
      headers: _header,
    ),
  );

  /// GET amplop utuh, untuk daftar yang membawa data tambahan
  /// di luar `data` (mis. pilihan filter arsip surat).
  Future<Map<String, dynamic>> getAmplop(
    String path, [
    Map<String, String?>? parameter,
  ]) => kirimAmplop(
    () => _klien.get(
      _uri('$path${_query(parameter ?? const {})}'),
      headers: _header,
    ),
  );

  /// GET daftar berpaginasi: data + meta halaman.
  Future<Halaman<T>> getHalaman<T>(
    String path,
    Map<String, String?> parameter,
    T Function(Map<String, dynamic>) petakan,
  ) async {
    final amplop = await kirimAmplop(
      () => _klien.get(_uri('$path${_query(parameter)}'), headers: _header),
    );
    return _halamanDari(amplop, petakan);
  }

  /// POST daftar berpaginasi (cari: kata kunci di body, §4).
  Future<Halaman<T>> postHalaman<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic>) petakan,
  ) async {
    final amplop = await kirimAmplop(
      () => _klien.post(_uri(path), headers: _header, body: jsonEncode(body)),
    );
    return _halamanDari(amplop, petakan);
  }

  Halaman<T> _halamanDari<T>(
    Map<String, dynamic> amplop,
    T Function(Map<String, dynamic>) petakan,
  ) {
    final meta = (amplop['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Halaman(
      items: ((amplop['data'] as List?) ?? const [])
          .map((e) => petakan((e as Map).cast<String, dynamic>()))
          .toList(),
      halaman: (meta['halaman'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? 0,
      halamanTerakhir: (meta['halaman_terakhir'] as num?)?.toInt() ?? 1,
    );
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _kirim(
    () => _klien.post(
      _uri(path),
      headers: _header,
      body: jsonEncode(body ?? const {}),
    ),
  );

  Future<dynamic> put(String path, Map<String, dynamic> body) => _kirim(
    () => _klien.put(_uri(path), headers: _header, body: jsonEncode(body)),
  );

  Future<dynamic> patch(String path, Map<String, dynamic> body) => _kirim(
    () => _klien.patch(_uri(path), headers: _header, body: jsonEncode(body)),
  );

  Future<dynamic> delete(String path, [Map<String, dynamic>? body]) => _kirim(
    () => _klien.delete(
      _uri(path),
      headers: _header,
      body: body == null ? null : jsonEncode(body),
    ),
  );

  /// Kirim multipart (unggah foto). Ubah data dikirim POST
  /// _method=PUT karena PHP tidak membaca berkas pada PUT murni.
  Future<dynamic> kirimMultipart(
    String path, {
    required Map<String, String> kolom,
    String? berkasPath,
    String kolomBerkas = 'foto',
    bool sebagaiPut = false,
  }) {
    return _kirim(() async {
      final permintaan = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll({
          'Accept': 'application/json',
          'X-AwanDesa-App': versiApp,
          if (token != null) 'Authorization': 'Bearer $token',
        })
        ..fields.addAll({...kolom, if (sebagaiPut) '_method': 'PUT'});
      if (berkasPath != null) {
        permintaan.files.add(
          await http.MultipartFile.fromPath(kolomBerkas, berkasPath),
        );
      }
      final aliran = await _klien.send(permintaan);
      return http.Response.fromStream(aliran);
    });
  }

  /// Unduh berkas (PDF/CSV). Galat JSON tetap jadi GalatApi,
  /// termasuk 428 konfirmasi sandi untuk ekspor.
  Future<BerkasUnduhan> unduh(
    String path, {
    Map<String, String?> parameter = const {},
    required String namaCadangan,
  }) async {
    final respons = await _mentah(
      () => _klien.get(
        _uri('$path${_query(parameter)}'),
        headers: {..._header, 'Accept': '*/*'},
      ),
    );
    if (respons.statusCode >= 200 && respons.statusCode < 300) {
      final disposisi = respons.headers['content-disposition'] ?? '';
      final cocok = RegExp(r'filename="?([^";]+)"?').firstMatch(disposisi);
      return BerkasUnduhan(cocok?.group(1) ?? namaCadangan, respons.bodyBytes);
    }
    // Galat: lempar lewat jalur amplop yang sama.
    await kirimAmplop(() async => respons);
    throw const GalatApi('Unduhan gagal.');
  }

  /// Buka jendela aksi sensitif untuk token ini (kontrak §2.3).
  Future<void> konfirmasiSandi(String password) async =>
      post('/auth/konfirmasi-sandi', {'password': password});

  // --- Endpoint fondasi (kontrak §2, §5.1) ---

  Future<IdentitasDesa> identitas() async {
    final data = await get('/identitas');
    if (data is! Map) {
      throw const GalatApi(
        'Alamat ini bukan webapp AwanDesa. Periksa alamat desanya.',
      );
    }
    return IdentitasDesa.dariJson(data.cast<String, dynamic>());
  }

  Future<SesiAkun> login({
    required String username,
    required String password,
    required String namaPerangkat,
  }) async {
    final data = await post('/auth/login', {
      'username': username,
      'password': password,
      'nama_perangkat': namaPerangkat,
    });
    return SesiAkun.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<SesiAkun> saya() async {
    final data = await get('/auth/saya');
    return SesiAkun.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<void> keluar() async => post('/auth/keluar');

  Future<Map<String, dynamic>> beranda() async {
    final data = await get('/beranda');
    return (data as Map).cast<String, dynamic>();
  }

  Future<({int total, List<ItemNotifikasi> items})> notifikasi() async {
    final data = await get('/notifikasi');
    final peta = (data as Map).cast<String, dynamic>();
    return (
      total: (peta['total'] as num?)?.toInt() ?? 0,
      items: ((peta['items'] as List?) ?? const [])
          .map(
            (e) => ItemNotifikasi.dariJson((e as Map).cast<String, dynamic>()),
          )
          .toList(),
    );
  }

  Future<List<TokenPerangkat>> daftarToken() async {
    final data = await get('/auth/token');
    return ((data as List?) ?? const [])
        .map((e) => TokenPerangkat.dariJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> cabutToken(int id) async => delete('/auth/token/$id');

  Future<void> gantiTema(String tema) async =>
      patch('/profil/tema', {'tema': tema});

  Future<void> gantiSandi({
    required String saatIni,
    required String baru,
  }) async => post('/auth/ganti-sandi', {
    'password_saat_ini': saatIni,
    'password_baru': baru,
    'password_baru_confirmation': baru,
  });
}
