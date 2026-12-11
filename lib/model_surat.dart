// Model Layanan Surat (kontrak §5.5).
// Bentuk JSON persis balasan SuratService panel/API.

int? _int(dynamic v) => (v as num?)?.toInt();
String? _teks(dynamic v) => v is String && v.trim().isNotEmpty ? v : null;
bool _bool(dynamic v) => v == true || v == 1;
Map<String, dynamic> _peta(dynamic v) =>
    (v as Map?)?.cast<String, dynamic>() ?? const {};

/// Satu baris arsip surat (daftar; tanpa snapshot/NIK).
class BarisSurat {
  const BarisSurat({
    required this.id,
    this.nomorLengkap,
    this.jenisNama,
    this.namaWarga,
    this.sumberManual = false,
    this.tanggalTerbit,
    this.penerbitNama,
    this.status = 'terbit',
  });

  final int id;
  final String? nomorLengkap;
  final String? jenisNama;
  final String? namaWarga;
  final bool sumberManual;
  final String? tanggalTerbit; // Y-m-d kalender Jakarta
  final String? penerbitNama;
  final String status; // terbit | dibatalkan

  bool get dibatalkan => status == 'dibatalkan';
  String get statusLabel => dibatalkan ? 'Dibatalkan' : 'Terbit';

  factory BarisSurat.dariJson(Map<String, dynamic> j) => BarisSurat(
    id: _int(j['id']) ?? 0,
    nomorLengkap: _teks(j['nomor_lengkap']),
    jenisNama: _teks(j['jenis_nama']),
    namaWarga: _teks(j['nama_warga']),
    sumberManual: _bool(j['sumber_manual']),
    tanggalTerbit: _teks(j['tanggal_terbit']),
    penerbitNama: _teks(j['penerbit_nama']),
    status: j['status'] as String? ?? 'terbit',
  );
}

/// Kop surat dari snapshot/formulir.
class KopSurat {
  const KopSurat(this.j);

  final Map<String, dynamic> j;

  String? get namaDesa => _teks(j['nama_desa']);
  String? get kecamatan => _teks(j['kecamatan']);
  String? get kabupaten => _teks(j['kabupaten']);
  String? get provinsi => _teks(j['provinsi']);
  String? get alamat => _teks(j['alamat']);
  String? get telepon => _teks(j['telepon']);
  String? get email => _teks(j['email']);
  String? get website => _teks(j['website']);
  String? get kodePos => _teks(j['kode_pos']);
  String? get logoUrl => _teks(j['logo_url']);

  String get barisWilayah => [
    if (kecamatan != null) 'Kecamatan $kecamatan',
    if (kabupaten != null) 'Kabupaten $kabupaten',
    ?provinsi,
  ].join(' · ');

  String get barisKontak => [
    ?alamat,
    if (kodePos != null) 'Kode Pos $kodePos',
    if (telepon != null) 'Telp. $telepon',
    ?email,
    ?website,
  ].join(' · ');
}

class PenandatanganSurat {
  const PenandatanganSurat({
    this.nama,
    this.jabatan,
    this.keterangan,
    this.mode,
  });

  final String? nama;
  final String? jabatan;
  final String? keterangan;
  final String? mode; // kepala | an_sekdes | plt

  factory PenandatanganSurat.dariJson(Map<String, dynamic> j) =>
      PenandatanganSurat(
        nama: _teks(j['nama']),
        jabatan: _teks(j['jabatan']),
        keterangan: _teks(j['keterangan']),
        mode: _teks(j['mode']),
      );
}

/// Detail arsip: snapshot isi persis saat terbit.
class DetailSurat {
  const DetailSurat(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String? get nomorLengkap => _teks(j['nomor_lengkap']);
  String? get jenisNama => _teks(j['jenis_nama']);
  String? get kodeKlasifikasi => _teks(j['kode_klasifikasi']);
  String? get namaWarga => _teks(j['nama_warga']);
  bool get sumberManual => _bool(j['sumber_manual']);
  String? get keperluan => _teks(j['keperluan']);
  String get isiHtml => j['isi_html'] as String? ?? '';
  String? get tanggalLabel => _teks(j['tanggal_label']);
  String? get penerbitNama => _teks(j['penerbit_nama']);
  String get status => j['status'] as String? ?? 'terbit';
  bool get dibatalkan => status == 'dibatalkan';
  String? get alasanBatal => _teks(j['alasan_batal']);
  String? get dibatalkanLabel => _teks(j['dibatalkan_label']);
  KopSurat get kop => KopSurat(_peta(j['kop']));
  PenandatanganSurat get penandatangan =>
      PenandatanganSurat.dariJson(_peta(j['penandatangan']));

  List<({String label, String nilai})> get isianTambahan =>
      ((j['isian_tambahan'] as List?) ?? const []).map((e) {
        final m = _peta(e);
        return (
          label: m['label'] as String? ?? '${m['kunci'] ?? ''}',
          nilai: '${m['nilai'] ?? ''}',
        );
      }).toList();
}

/// Definisi satu field dinamis jenis surat.
/// tipe: teks | angka | tanggal | jam (definisi server).
class FieldSurat {
  const FieldSurat({
    required this.kunci,
    required this.label,
    required this.tipe,
    required this.wajib,
  });

  final String kunci;
  final String label;
  final String tipe;
  final bool wajib;

  factory FieldSurat.dariJson(Map<String, dynamic> j) => FieldSurat(
    kunci: j['kunci'] as String? ?? '',
    label: j['label'] as String? ?? (j['kunci'] as String? ?? ''),
    tipe: j['tipe'] as String? ?? 'teks',
    wajib: _bool(j['wajib']),
  );
}

class JenisSuratPilihan {
  const JenisSuratPilihan({
    required this.id,
    required this.nama,
    this.kunciBaku,
    this.kodeKlasifikasi,
    this.izinkanNonaktif = false,
    this.fieldTambahan = const [],
  });

  final int id;
  final String nama;
  final String? kunciBaku;
  final String? kodeKlasifikasi;
  final bool izinkanNonaktif;
  final List<FieldSurat> fieldTambahan;

  factory JenisSuratPilihan.dariJson(Map<String, dynamic> j) =>
      JenisSuratPilihan(
        id: _int(j['id']) ?? 0,
        nama: j['nama'] as String? ?? '',
        kunciBaku: _teks(j['kunci_baku']),
        kodeKlasifikasi: _teks(j['kode_klasifikasi']),
        izinkanNonaktif: _bool(j['izinkan_nonaktif']),
        fieldTambahan: ((j['field_tambahan'] as List?) ?? const [])
            .map((e) => FieldSurat.dariJson(_peta(e)))
            .toList(),
      );
}

class PerangkatPenandatangan {
  const PerangkatPenandatangan({
    required this.id,
    required this.nama,
    this.jabatan,
  });

  final int id;
  final String nama;
  final String? jabatan;

  factory PerangkatPenandatangan.dariJson(Map<String, dynamic> j) =>
      PerangkatPenandatangan(
        id: _int(j['id']) ?? 0,
        nama: j['nama'] as String? ?? '',
        jabatan: _teks(j['jabatan']),
      );
}

/// Data GET /surat/formulir: jenis aktif, penandatangan layak,
/// pola nomor, kop, tanggal hari ini, izin tampilan.
class FormulirSurat {
  const FormulirSurat(this.j);

  final Map<String, dynamic> j;

  List<JenisSuratPilihan> get jenis => ((j['jenis'] as List?) ?? const [])
      .map((e) => JenisSuratPilihan.dariJson(_peta(e)))
      .toList();

  List<PerangkatPenandatangan> get perangkat =>
      ((j['perangkat'] as List?) ?? const [])
          .map((e) => PerangkatPenandatangan.dariJson(_peta(e)))
          .toList();

  Map<String, dynamic> get _tanda => _peta(j['penandatangan']);
  String? get kepalaNama => _teks(_tanda['kepala_nama']);
  bool get kepalaMasaLewat => _bool(_tanda['kepala_masa_lewat']);
  String? get kepalaSelesai => _teks(_tanda['kepala_selesai']);
  String? get sekdesNama => _teks(_tanda['sekdes_nama']);
  bool get sekdesMasaLewat => _bool(_tanda['sekdes_masa_lewat']);
  String? get sekdesSelesai => _teks(_tanda['sekdes_selesai']);

  KopSurat get kop => KopSurat(_peta(j['kop']));
  String? get polaNomor => _teks(j['pola_nomor']);
  String? get tanggalLabel => _teks(j['tanggal_label']);
  bool get bolehLihatPenduduk => _bool(j['boleh_lihat_penduduk']);
}

/// Hasil autocomplete penduduk untuk surat (NIK tersamar).
class CalonWargaSurat {
  const CalonWargaSurat({
    required this.id,
    required this.nama,
    this.nikMasked,
    this.statusAktif = 'aktif',
  });

  final int id;
  final String nama;
  final String? nikMasked;
  final String statusAktif;

  factory CalonWargaSurat.dariJson(Map<String, dynamic> j) => CalonWargaSurat(
    id: _int(j['id']) ?? 0,
    nama: j['nama'] as String? ?? '',
    nikMasked: _teks(j['nik_masked']),
    statusAktif: j['status_aktif'] as String? ?? 'aktif',
  );
}

/// Render pratinjau tanpa menyimpan (nomor belum ada).
class PratinjauSurat {
  const PratinjauSurat(this.j);

  final Map<String, dynamic> j;

  KopSurat get kop => KopSurat(_peta(j['kop']));
  String? get jenisNama => _teks(_peta(j['jenis'])['nama']);
  String? get tanggalLabel => _teks(j['tanggal_label']);
  String? get keperluan => _teks(j['keperluan']);
  String get isiHtml => j['isi_html'] as String? ?? '';
  String? get namaWarga => _teks(j['nama_warga']);
  bool get sumberManual => _bool(j['sumber_manual']);
  PenandatanganSurat get penandatangan =>
      PenandatanganSurat.dariJson(_peta(j['penandatangan']));
}

/// Balasan ringkas sesudah terbit (nomor beku dari server).
class SuratTerbit {
  const SuratTerbit(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String? get nomorLengkap => _teks(j['nomor_lengkap']);
  String? get jenisNama => _teks(_peta(j['jenis'])['nama']);
  String? get namaWarga => _teks(j['nama_warga']);
  String? get tanggalLabel => _teks(j['tanggal_label']);
  String get status => j['status'] as String? ?? 'terbit';
}
