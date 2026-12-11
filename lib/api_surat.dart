import 'api.dart';
import 'model_kependudukan.dart';
import 'model_surat.dart';

/// Endpoint Layanan Surat (kontrak §5.5).
extension ApiSurat on KlienApi {
  Map<String, String?> _filterArsip(Map<String, String?> filter) => {
    'q': filter['q'],
    'jenis_surat_id': filter['jenis_surat_id'],
    'status': filter['status'],
    'dari': filter['dari'],
    'sampai': filter['sampai'],
  };

  /// Arsip berpaginasi + daftar jenis (termasuk nonaktif) untuk
  /// filter, sama panel. Amplop membawa `jenis` di luar data.
  Future<({Halaman<BarisSurat> halaman, List<Pilihan> jenis})> arsipSurat({
    Map<String, String?> filter = const {},
    int halaman = 1,
  }) async {
    final amplop = await getAmplop('/surat', {
      ..._filterArsip(filter),
      'halaman': '$halaman',
    });
    final meta = (amplop['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    return (
      halaman: Halaman(
        items: ((amplop['data'] as List?) ?? const [])
            .map((e) => BarisSurat.dariJson((e as Map).cast<String, dynamic>()))
            .toList(),
        halaman: (meta['halaman'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? 0,
        halamanTerakhir: (meta['halaman_terakhir'] as num?)?.toInt() ?? 1,
      ),
      jenis: ((amplop['jenis'] as List?) ?? const []).map((e) {
        final m = (e as Map).cast<String, dynamic>();
        return Pilihan(
          (m['id'] as num?)?.toInt() ?? 0,
          m['nama'] as String? ?? '',
        );
      }).toList(),
    );
  }

  Future<DetailSurat> detailSurat(int id) async {
    final data = await get('/surat/$id');
    return DetailSurat((data as Map).cast<String, dynamic>());
  }

  /// Batal beralasan; nomor tidak dipakai ulang.
  Future<DetailSurat> batalSurat(int id, String alasan) async {
    final data = await post('/surat/$id/batal', {'alasan_batal': alasan});
    return DetailSurat((data as Map).cast<String, dynamic>());
  }

  Future<BerkasUnduhan> eksporSurat(Map<String, String?> filter) => unduh(
    '/surat/ekspor',
    parameter: _filterArsip(filter),
    namaCadangan: 'arsip-surat.csv',
  );

  /// Cetak PDF A4/F4 satu halaman dari snapshot beku.
  Future<BerkasUnduhan> cetakSurat(int id, {String kertas = 'A4'}) => unduh(
    '/surat/$id/cetak',
    parameter: {'kertas': kertas},
    namaCadangan: 'surat-$id.pdf',
  );

  // --- Buat surat ---

  Future<FormulirSurat> formulirSurat() async {
    final data = await get('/surat/formulir');
    return FormulirSurat((data as Map).cast<String, dynamic>());
  }

  /// Autocomplete penduduk tercatat; kata kunci di body POST
  /// agar NIK lengkap tidak masuk URL, hasil tersamar.
  Future<List<CalonWargaSurat>> cariPendudukSurat(String q) async {
    final data = await post('/surat/cari-penduduk', {'q': q});
    return ((data as List?) ?? const [])
        .map(
          (e) => CalonWargaSurat.dariJson((e as Map).cast<String, dynamic>()),
        )
        .toList();
  }

  Future<PratinjauSurat> pratinjauSurat(Map<String, dynamic> body) async {
    final data = await post('/surat/pratinjau', body);
    return PratinjauSurat((data as Map).cast<String, dynamic>());
  }

  /// Terbitkan; nomor ditentukan server.
  Future<SuratTerbit> terbitkanSurat(Map<String, dynamic> body) async {
    final data = await post('/surat', body);
    return SuratTerbit((data as Map).cast<String, dynamic>());
  }
}
