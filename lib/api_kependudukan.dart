import 'api.dart';
import 'model_kependudukan.dart';

/// Endpoint Penduduk + Keluarga + pilihan (kontrak §5.2, §5.3, §6).
extension ApiKependudukan on KlienApi {
  // --- Pilihan formulir bersama ---

  /// Kategori master aktif terkelompok: jenis → pilihan.
  Future<Map<String, List<Pilihan>>> pilihanKategori() async {
    final data = await get('/pilihan/kategori');
    final peta = (data as Map?)?.cast<String, dynamic>() ?? const {};
    return peta.map(
      (jenis, daftar) => MapEntry(
        jenis,
        ((daftar as List?) ?? const []).map((e) {
          final m = (e as Map).cast<String, dynamic>();
          return Pilihan(
            (m['id'] as num?)?.toInt() ?? 0,
            m['nama'] as String? ?? '',
          );
        }).toList(),
      ),
    );
  }

  Future<List<WilayahDusun>> wilayah() async {
    final data = await get('/wilayah');
    return ((data as List?) ?? const [])
        .map((e) => WilayahDusun.dariJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  // --- Penduduk ---

  Map<String, String?> _filterPenduduk(Map<String, String?> filter) => {
    'dusun_id': filter['dusun_id'],
    'rw_id': filter['rw_id'],
    'rt_id': filter['rt_id'],
    'status_domisili_id': filter['status_domisili_id'],
    'status_aktif': filter['status_aktif'],
  };

  Future<Halaman<BarisPenduduk>> daftarPenduduk({
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => getHalaman('/penduduk', {
    ..._filterPenduduk(filter),
    'halaman': '$halaman',
  }, BarisPenduduk.dariJson);

  /// Cari nama sebagian / NIK lengkap persis lewat POST body;
  /// hasil tetap tersamar (kontrak §4).
  Future<Halaman<BarisPenduduk>> cariPenduduk(
    String q, {
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => postHalaman('/penduduk/cari', {
    'q': q,
    ..._filterPenduduk(filter).entries
        .where((e) => e.value != null && e.value!.isNotEmpty)
        .fold(<String, dynamic>{}, (m, e) => m..[e.key] = e.value),
    'halaman': halaman,
  }, BarisPenduduk.dariJson);

  Future<DetailPenduduk> detailPenduduk(int id) async {
    final data = await get('/penduduk/$id');
    return DetailPenduduk((data as Map).cast<String, dynamic>());
  }

  Future<List<PilihanKeluarga>> cariKeluargaUntukFormulir(String q) async {
    final data = await post('/penduduk/cari-keluarga', {'q': q});
    return ((data as List?) ?? const [])
        .map(
          (e) => PilihanKeluarga.dariJson((e as Map).cast<String, dynamic>()),
        )
        .toList();
  }

  Future<DetailPenduduk> tambahPenduduk(
    Map<String, String> kolom, {
    String? fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/penduduk',
      kolom: kolom,
      berkasPath: fotoPath,
    );
    return DetailPenduduk((data as Map).cast<String, dynamic>());
  }

  Future<DetailPenduduk> ubahPenduduk(
    int id,
    Map<String, String> kolom, {
    String? fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/penduduk/$id',
      kolom: kolom,
      berkasPath: fotoPath,
      sebagaiPut: true,
    );
    return DetailPenduduk((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusPenduduk(
    int id, {
    required String alasan,
    required int versi,
  }) async => delete('/penduduk/$id', {'alasan_hapus': alasan, 'versi': versi});

  Future<RiwayatPeristiwa> riwayatPeristiwa(int pendudukId) async {
    final data = await get('/penduduk/$pendudukId/peristiwa');
    return RiwayatPeristiwa.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<void> catatPeristiwa(
    int pendudukId,
    Map<String, dynamic> body,
  ) async => post('/penduduk/$pendudukId/peristiwa', body);

  Future<void> koreksiPeristiwa(
    int pendudukId,
    int peristiwaId,
    Map<String, dynamic> body,
  ) async => post('/penduduk/$pendudukId/peristiwa/$peristiwaId/koreksi', body);

  Future<BerkasUnduhan> cetakPenduduk(Map<String, String?> filter) => unduh(
    '/penduduk/cetak',
    parameter: _filterPenduduk(filter),
    namaCadangan: 'daftar-penduduk.pdf',
  );

  /// Ekspor CSV 🔒: 428 bila jendela konfirmasi sandi belum dibuka.
  Future<BerkasUnduhan> eksporPenduduk(Map<String, String?> filter) => unduh(
    '/penduduk/ekspor',
    parameter: _filterPenduduk(filter),
    namaCadangan: 'penduduk.csv',
  );

  // --- Keluarga ---

  Map<String, String?> _filterKeluarga(Map<String, String?> filter) => {
    'dusun_id': filter['dusun_id'],
    'rw_id': filter['rw_id'],
    'rt_id': filter['rt_id'],
  };

  Future<Halaman<BarisKeluarga>> daftarKeluarga({
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => getHalaman('/keluarga', {
    ..._filterKeluarga(filter),
    'halaman': '$halaman',
  }, BarisKeluarga.dariJson);

  /// Cari nama kepala/alamat / nomor KK lengkap persis lewat
  /// POST body; hasil tetap tersamar.
  Future<Halaman<BarisKeluarga>> cariKeluarga(
    String q, {
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => postHalaman('/keluarga/cari', {
    'q': q,
    ..._filterKeluarga(filter).entries
        .where((e) => e.value != null && e.value!.isNotEmpty)
        .fold(<String, dynamic>{}, (m, e) => m..[e.key] = e.value),
    'halaman': halaman,
  }, BarisKeluarga.dariJson);

  Future<DetailKeluarga> detailKeluarga(int id) async {
    final data = await get('/keluarga/$id');
    return DetailKeluarga.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<List<CalonAnggota>> cariCalonAnggota(
    String q, {
    int? keluargaId,
  }) async {
    final data = await post('/keluarga/cari-anggota', {
      'q': q,
      'keluarga_id': ?keluargaId,
    });
    return ((data as List?) ?? const [])
        .map((e) => CalonAnggota.dariJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<DetailKeluarga> tambahKeluarga(Map<String, dynamic> body) async {
    final data = await post('/keluarga', body);
    return DetailKeluarga.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<DetailKeluarga> ubahKeluarga(int id, Map<String, dynamic> body) async {
    final data = await put('/keluarga/$id', body);
    return DetailKeluarga.dariJson((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusKeluarga(
    int id, {
    required String alasan,
    required int versi,
  }) async => delete('/keluarga/$id', {'alasan_hapus': alasan, 'versi': versi});

  Future<BerkasUnduhan> cetakKeluarga(Map<String, String?> filter) => unduh(
    '/keluarga/cetak',
    parameter: _filterKeluarga(filter),
    namaCadangan: 'daftar-keluarga.pdf',
  );
}
