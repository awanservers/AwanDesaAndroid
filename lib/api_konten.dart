import 'api.dart';
import 'model_kependudukan.dart';
import 'model_konten.dart';

/// Endpoint Konten (§5.6), Perangkat info saja (§5.4), dan
/// Statistik info saja (§5.9).
extension ApiKonten on KlienApi {
  // --- Artikel ---

  Future<Halaman<BarisArtikel>> daftarArtikel({
    String? q,
    String? status,
    int? kategoriArtikelId,
    int halaman = 1,
  }) => getHalaman('/konten/artikel', {
    'q': q,
    'status': status,
    'kategori_artikel_id': kategoriArtikelId?.toString(),
    'halaman': '$halaman',
  }, BarisArtikel.new);

  Future<DetailArtikel> detailArtikel(int id) async {
    final data = await get('/konten/artikel/$id');
    return DetailArtikel((data as Map).cast<String, dynamic>());
  }

  /// Buat artikel; sampul multipart opsional (kolom foto_sampul).
  Future<DetailArtikel> tambahArtikel(
    Map<String, String> kolom, {
    String? sampulPath,
  }) async {
    final data = await kirimMultipart(
      '/konten/artikel',
      kolom: kolom,
      berkasPath: sampulPath,
      kolomBerkas: 'foto_sampul',
    );
    return DetailArtikel((data as Map).cast<String, dynamic>());
  }

  /// Ubah artikel; ganti sampul POST _method=PUT multipart.
  Future<DetailArtikel> ubahArtikel(
    int id,
    Map<String, String> kolom, {
    String? sampulPath,
  }) async {
    final data = await kirimMultipart(
      '/konten/artikel/$id',
      kolom: kolom,
      berkasPath: sampulPath,
      kolomBerkas: 'foto_sampul',
      sebagaiPut: true,
    );
    return DetailArtikel((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusArtikel(int id) async => delete('/konten/artikel/$id');

  // --- Kategori artikel ---

  Future<List<KategoriArtikel>> daftarKategoriArtikel() async {
    final data = await get('/konten/kategori');
    final peta = (data as Map).cast<String, dynamic>();
    return ((peta['kategori'] as List?) ?? const [])
        .map((e) => KategoriArtikel((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<KategoriArtikel> tambahKategoriArtikel(
    Map<String, dynamic> body,
  ) async {
    final data = await post('/konten/kategori', body);
    return KategoriArtikel((data as Map).cast<String, dynamic>());
  }

  Future<KategoriArtikel> ubahKategoriArtikel(
    int id,
    Map<String, dynamic> body,
  ) async {
    final data = await put('/konten/kategori/$id', body);
    return KategoriArtikel((data as Map).cast<String, dynamic>());
  }

  /// Hapus kategori; artikelnya menjadi tanpa kategori.
  Future<void> hapusKategoriArtikel(int id) async =>
      delete('/konten/kategori/$id');

  // --- Galeri ---

  Future<List<FotoGaleri>> daftarGaleri() async {
    final data = await get('/konten/galeri');
    final peta = (data as Map).cast<String, dynamic>();
    return ((peta['galeri'] as List?) ?? const [])
        .map((e) => FotoGaleri((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Tambah foto galeri; foto multipart wajib (kolom foto).
  Future<FotoGaleri> tambahGaleri(
    Map<String, String> kolom, {
    required String fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/konten/galeri',
      kolom: kolom,
      berkasPath: fotoPath,
    );
    return FotoGaleri((data as Map).cast<String, dynamic>());
  }

  Future<FotoGaleri> ubahGaleri(
    int id,
    Map<String, String> kolom, {
    String? fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/konten/galeri/$id',
      kolom: kolom,
      berkasPath: fotoPath,
      sebagaiPut: true,
    );
    return FotoGaleri((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusGaleri(int id) async => delete('/konten/galeri/$id');

  // --- Agenda ---

  Future<List<AgendaDesa>> daftarAgenda() async {
    final data = await get('/konten/agenda');
    final peta = (data as Map).cast<String, dynamic>();
    return ((peta['agenda'] as List?) ?? const [])
        .map((e) => AgendaDesa((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<AgendaDesa> detailAgenda(int id) async {
    final data = await get('/konten/agenda/$id');
    return AgendaDesa((data as Map).cast<String, dynamic>());
  }

  Future<AgendaDesa> tambahAgenda(Map<String, dynamic> body) async {
    final data = await post('/konten/agenda', body);
    return AgendaDesa((data as Map).cast<String, dynamic>());
  }

  Future<AgendaDesa> ubahAgenda(int id, Map<String, dynamic> body) async {
    final data = await put('/konten/agenda/$id', body);
    return AgendaDesa((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusAgenda(int id) async => delete('/konten/agenda/$id');

  // --- Pengumuman ---

  Future<List<PengumumanDesa>> daftarPengumuman() async {
    final data = await get('/konten/pengumuman');
    final peta = (data as Map).cast<String, dynamic>();
    return ((peta['pengumuman'] as List?) ?? const [])
        .map((e) => PengumumanDesa((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<PengumumanDesa> detailPengumuman(int id) async {
    final data = await get('/konten/pengumuman/$id');
    return PengumumanDesa((data as Map).cast<String, dynamic>());
  }

  Future<PengumumanDesa> tambahPengumuman(Map<String, dynamic> body) async {
    final data = await post('/konten/pengumuman', body);
    return PengumumanDesa((data as Map).cast<String, dynamic>());
  }

  Future<PengumumanDesa> ubahPengumuman(
    int id,
    Map<String, dynamic> body,
  ) async {
    final data = await put('/konten/pengumuman/$id', body);
    return PengumumanDesa((data as Map).cast<String, dynamic>());
  }

  Future<void> hapusPengumuman(int id) async =>
      delete('/konten/pengumuman/$id');

  // --- Sambutan + foto sampul beranda ---

  Future<SambutanDesa> sambutan() async {
    final data = await get('/konten/sambutan');
    return SambutanDesa((data as Map).cast<String, dynamic>());
  }

  /// Simpan sambutan (konten.ubah); sampul multipart opsional,
  /// hapus sampul lewat kolom hapus_foto_sampul=1.
  Future<SambutanDesa> simpanSambutan(
    Map<String, String> kolom, {
    String? sampulPath,
  }) async {
    final data = await kirimMultipart(
      '/konten/sambutan',
      kolom: kolom,
      berkasPath: sampulPath,
      kolomBerkas: 'foto_sampul',
    );
    return SambutanDesa((data as Map).cast<String, dynamic>());
  }

  // --- Perangkat Desa (info saja) ---

  Future<Halaman<PerangkatDesaInfo>> daftarPerangkat({
    String? q,
    String? status,
    int halaman = 1,
  }) => getHalaman('/perangkat', {
    'q': q,
    'status': status,
    'halaman': '$halaman',
  }, PerangkatDesaInfo.new);

  Future<PerangkatDesaInfo> detailPerangkat(int id) async {
    final data = await get('/perangkat/$id');
    return PerangkatDesaInfo((data as Map).cast<String, dynamic>());
  }

  // --- Statistik (info saja) ---

  Future<StatistikDesa> statistik({String? tanggal}) async {
    final data = await get('/statistik', {'tanggal': tanggal});
    return StatistikDesa((data as Map).cast<String, dynamic>());
  }
}
