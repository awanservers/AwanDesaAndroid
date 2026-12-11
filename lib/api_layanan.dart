import 'api.dart';
import 'model_kependudukan.dart';
import 'model_layanan.dart';

/// Endpoint Pengaduan (kontrak §5.7) + Inventaris (§5.8).
extension ApiLayanan on KlienApi {
  // --- Pengaduan ---

  Map<String, String?> _filterPengaduan(Map<String, String?> filter) => {
    'q': filter['q'],
    'status': filter['status'],
    'kategori': filter['kategori'],
  };

  Future<Halaman<BarisPengaduan>> daftarPengaduan({
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => getHalaman('/pengaduan', {
    ..._filterPengaduan(filter),
    'halaman': '$halaman',
  }, BarisPengaduan.dariJson);

  Future<DetailPengaduan> detailPengaduan(int id) async {
    final data = await get('/pengaduan/$id');
    return DetailPengaduan((data as Map).cast<String, dynamic>());
  }

  /// Ubah status + catatan tindak lanjut.
  Future<DetailPengaduan> ubahPengaduan(
    int id, {
    required String status,
    String? catatanInternal,
  }) async {
    final data = await put('/pengaduan/$id', {
      'status': status,
      'catatan_internal': catatanInternal,
    });
    return DetailPengaduan((data as Map).cast<String, dynamic>());
  }

  /// Hapus spam beserta fotonya.
  Future<void> hapusPengaduan(int id) async => delete('/pengaduan/$id');

  /// Cetak PDF daftar sesuai filter (tanpa HP/isi/catatan).
  Future<BerkasUnduhan> cetakPengaduan(Map<String, String?> filter) => unduh(
    '/pengaduan/cetak',
    parameter: _filterPengaduan(filter),
    namaCadangan: 'daftar-pengaduan.pdf',
  );

  // --- Inventaris ---

  Map<String, String?> _filterInventaris(Map<String, String?> filter) => {
    'q': filter['q'],
    'kategori': filter['kategori'],
    'kondisi': filter['kondisi'],
    'lokasi': filter['lokasi'],
    'status': filter['status'],
    'urut': filter['urut'],
  };

  Future<Halaman<BarisAset>> daftarInventaris({
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) => getHalaman('/inventaris', {
    ..._filterInventaris(filter),
    'halaman': '$halaman',
  }, BarisAset.new);

  Future<DetailAset> detailAset(int id) async {
    final data = await get('/inventaris/$id');
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  /// Hasil scan label: kode tercetak, id, atau URL label lama.
  /// Kode tak dikenal dijawab 404 kode_label_tidak_dikenal.
  Future<DetailAset> asetDariKode(String kode) async {
    final data = await get(
      '/inventaris/kode/${Uri.encodeComponent(kode.trim())}',
    );
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  Future<DetailAset> tambahAset(
    Map<String, String> kolom, {
    String? fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/inventaris',
      kolom: kolom,
      berkasPath: fotoPath,
    );
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  /// Ubah aset; massal jumlah >1 menjadi satuan dijawab 409
  /// massal_tidak_bisa_satuan dengan galat kolom pencatatan.
  Future<DetailAset> ubahAset(
    int id,
    Map<String, String> kolom, {
    String? fotoPath,
  }) async {
    final data = await kirimMultipart(
      '/inventaris/$id',
      kolom: kolom,
      berkasPath: fotoPath,
      sebagaiPut: true,
    );
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  Future<DetailAset> hapuskanAset(
    int id, {
    required String alasan,
    required String tanggal,
  }) async {
    final data = await post('/inventaris/$id/hapuskan', {
      'alasan_penghapusan': alasan,
      'tanggal_penghapusan': tanggal,
    });
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  Future<DetailAset> pulihkanAset(int id) async {
    final data = await post('/inventaris/$id/pulihkan');
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  /// Hapus permanen 🔒: server menjawab 428 bila jendela
  /// konfirmasi sandi belum dibuka (pola F2).
  Future<void> hapusPermanenAset(int id) async => delete('/inventaris/$id');

  Future<DetailAset> pinjamkanAset(int id, Map<String, dynamic> body) async {
    final data = await post('/inventaris/$id/pinjamkan', body);
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  Future<DetailAset> kembalikanAset(
    int id,
    int peminjamanId,
    Map<String, dynamic> body,
  ) async {
    final data = await post(
      '/inventaris/$id/peminjaman/$peminjamanId/kembalikan',
      body,
    );
    return DetailAset((data as Map).cast<String, dynamic>());
  }

  Future<BerkasUnduhan> eksporInventaris(Map<String, String?> filter) => unduh(
    '/inventaris/ekspor',
    parameter: _filterInventaris(filter),
    namaCadangan: 'inventaris.csv',
  );

  Future<BerkasUnduhan> cetakInventaris(Map<String, String?> filter) => unduh(
    '/inventaris/cetak',
    parameter: _filterInventaris(filter),
    namaCadangan: 'laporan-inventaris.pdf',
  );

  /// PDF label QR aset aktif terfilter.
  Future<BerkasUnduhan> labelInventaris(Map<String, String?> filter) => unduh(
    '/inventaris/label',
    parameter: _filterInventaris(filter),
    namaCadangan: 'label-inventaris.pdf',
  );

  /// PDF label QR satu aset/kelompok massal.
  Future<BerkasUnduhan> labelAset(int id, String kode) =>
      unduh('/inventaris/$id/label', namaCadangan: 'label-$kode.pdf');
}
