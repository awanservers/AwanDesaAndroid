// Model Konten (§5.6), Perangkat info saja (§5.4), dan
// Statistik info saja (§5.9). Bentuk JSON persis balasan
// service panel (Konten*Service, PerangkatController,
// StatistikService).

int? _int(dynamic v) => (v as num?)?.toInt();
double _double(dynamic v) => (v as num?)?.toDouble() ?? 0;
String? _teks(dynamic v) => v is String && v.isNotEmpty ? v : null;
bool _bool(dynamic v) => v == true || v == 1;

const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Waktu tampil server '11/12/2026, 19:30' (jam Jakarta) menjadi
/// '11 Desember 2026, 19.30 WIB'. Kosong bila tidak ada.
String waktuKontenTampil(String? tampil) {
  if (tampil == null || tampil.isEmpty) return '-';
  final cocok = RegExp(r'^(\d{2})/(\d{2})/(\d{4}), (\d{2}):(\d{2})$')
      .firstMatch(tampil);
  if (cocok == null) return tampil;
  final hari = int.parse(cocok.group(1)!);
  final bulan = int.parse(cocok.group(2)!);
  if (bulan < 1 || bulan > 12) return tampil;
  return '$hari ${_bulan[bulan - 1]} ${cocok.group(3)}, '
      '${cocok.group(4)}.${cocok.group(5)} WIB';
}

/// Isian formulir server '2026-12-11T19:30' (jam dinding
/// Jakarta) menjadi DateTime komponen apa adanya, tanpa
/// geser zona waktu perangkat.
DateTime? waktuFormulirKeDateTime(String? nilai) {
  if (nilai == null || nilai.length < 16) return null;
  final cocok = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})')
      .firstMatch(nilai);
  if (cocok == null) return null;
  return DateTime(
    int.parse(cocok.group(1)!),
    int.parse(cocok.group(2)!),
    int.parse(cocok.group(3)!),
    int.parse(cocok.group(4)!),
    int.parse(cocok.group(5)!),
  );
}

/// DateTime pilihan pemilih tanggal/jam menjadi isian formulir
/// server '2026-12-11T19:30'.
String dateTimeKeFormulir(DateTime t) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${dua(t.month)}-${dua(t.day)}T${dua(t.hour)}:${dua(t.minute)}';
}

/// Label tanggal-jam pilihan untuk kolom formulir.
String labelWaktuPilihan(DateTime? t) {
  if (t == null) return 'Belum dipilih';
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${t.day} ${_bulan[t.month - 1]} ${t.year}, '
      '${dua(t.hour)}.${dua(t.minute)} WIB';
}

// --- Artikel + kategori ---

/// Baris daftar artikel.
class BarisArtikel {
  const BarisArtikel(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get judul => j['judul'] as String? ?? '';
  String get status => j['status'] as String? ?? 'draf';
  bool get terbitPublik => _bool(j['terbit_publik']);
  bool get terjadwal => status == 'terbit' && !terbitPublik;
  String get statusLabel =>
      status == 'draf' ? 'Draf' : (terjadwal ? 'Terjadwal' : 'Terbit');
  int? get kategoriId => _int((j['kategori'] as Map?)?['id']);
  String? get kategoriNama => _teks((j['kategori'] as Map?)?['nama']);
  String? get fotoSampulUrl => _teks(j['foto_sampul_url']);
  String? get diterbitkanPadaTampil => _teks(j['diterbitkan_pada']);
}

/// Detail artikel formulir ubah + pilihan kategori/status.
/// Balasan aksi tulis tanpa izin lihat tidak membawa detail
/// penuh; layar hanya memakai id/judul/statusnya.
class DetailArtikel extends BarisArtikel {
  const DetailArtikel(super.j);

  int? get kategoriArtikelId => _int(j['kategori_artikel_id']);
  String? get ringkasan => _teks(j['ringkasan']);
  String get isi => j['isi'] as String? ?? '';
  String? get diterbitkanPadaFormulir => _teks(j['diterbitkan_pada']);
  String? get diterbitkanPadaLabel =>
      _teks(j['diterbitkan_pada_tampil']) ?? diterbitkanPadaTampil;
  List<({int id, String nama})> get kategoriPilihan =>
      ((j['kategori_pilihan'] as List?) ?? const []).map((e) {
        final m = (e as Map).cast<String, dynamic>();
        return (id: _int(m['id']) ?? 0, nama: m['nama'] as String? ?? '');
      }).toList();
}

/// Kategori artikel + jumlah artikelnya.
class KategoriArtikel {
  const KategoriArtikel(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get nama => j['nama'] as String? ?? '';
  int get urutan => _int(j['urutan']) ?? 0;
  int get jumlahArtikel => _int(j['jumlah_artikel']) ?? 0;
}

// --- Galeri ---

class FotoGaleri {
  const FotoGaleri(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String? get fotoUrl => _teks(j['foto_url']);
  String? get keterangan => _teks(j['keterangan']);
  int get urutan => _int(j['urutan']) ?? 0;
}

// --- Agenda ---

class AgendaDesa {
  const AgendaDesa(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get judul => j['judul'] as String? ?? '';
  String? get lokasi => _teks(j['lokasi']);
  String? get keterangan => _teks(j['keterangan']);
  bool get mendatang => _bool(j['mendatang']);

  /// Daftar: mulai_pada bentuk tampil server.
  String? get mulaiTampil =>
      _teks(j['mulai_pada_tampil']) ?? _teks(j['mulai_pada']);
  String? get selesaiTampil =>
      _teks(j['selesai_pada_tampil']) ?? _teks(j['selesai_pada']);

  /// Detail: mulai_pada bentuk isian formulir.
  String? get mulaiFormulir => _teks(j['mulai_pada']);
  String? get selesaiFormulir => _teks(j['selesai_pada']);
}

// --- Pengumuman ---

class PengumumanDesa {
  const PengumumanDesa(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get judul => j['judul'] as String? ?? '';
  String get isi => j['isi'] as String? ?? '';
  String get statusTampil => j['status_tampil'] as String? ?? 'aktif';
  String get statusLabel => switch (statusTampil) {
    'belum_tampil' => 'Belum tampil',
    'kedaluwarsa' => 'Kedaluwarsa',
    _ => 'Aktif',
  };

  String? get mulaiTampil =>
      _teks(j['mulai_tampil_pada_tampil']) ?? _teks(j['mulai_tampil_pada']);
  String? get berakhirTampil =>
      _teks(j['berakhir_tampil_pada_tampil']) ??
      _teks(j['berakhir_tampil_pada']);
  String? get mulaiFormulir => _teks(j['mulai_tampil_pada']);
  String? get berakhirFormulir => _teks(j['berakhir_tampil_pada']);
}

// --- Sambutan ---

class SambutanDesa {
  const SambutanDesa(this.j);

  final Map<String, dynamic> j;

  String? get namaKepalaDesa => _teks(j['nama_kepala_desa']);
  String? get sambutan => _teks(j['sambutan_kepala_desa']);
  String? get fotoSampulUrl => _teks(j['foto_sampul_url']);
  bool get bolehUbah => _bool((j['izin'] as Map?)?['ubah']);
}

// --- Perangkat Desa (info saja) ---

class PerangkatDesaInfo {
  const PerangkatDesaInfo(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get nama => j['nama'] as String? ?? '';
  String get jabatan => j['jabatan'] as String? ?? '';
  String? get mulai => _teks(j['mulai']);
  String? get selesai => _teks(j['selesai']);
  String get status => j['status'] as String? ?? 'aktif';
  bool get masaLewat => _bool(j['masa_lewat']);
  bool get masihMenjabat => _bool(j['masih_menjabat']);
  String? get fotoUrl => _teks(j['foto_url']);

  String get statusLabel {
    if (masaLewat) return 'Masa jabatan lewat';
    return status == 'aktif' ? 'Aktif' : 'Nonaktif';
  }
}

// --- Statistik (info saja) ---

/// Satu baris sebaran kategori statistik.
class BarisStatistik {
  const BarisStatistik({
    required this.label,
    required this.jumlah,
    required this.persen,
  });

  final String label;
  final int jumlah;
  final double persen;

  factory BarisStatistik.dariJson(Map<String, dynamic> j) => BarisStatistik(
    label: j['label'] as String? ?? '',
    jumlah: _int(j['jumlah']) ?? 0,
    persen: _double(j['persen']),
  );

  String get persenLabel =>
      '${persen.toStringAsFixed(1).replaceAll('.', ',')}%';
}

class StatistikDesa {
  const StatistikDesa(this.j);

  final Map<String, dynamic> j;

  String? get tanggalAcuan => _teks(j['tanggal_acuan']);
  int get totalAktif => _int(j['total_aktif']) ?? 0;
  int get lakiLaki => _int(j['laki_laki']) ?? 0;
  int get perempuan => _int(j['perempuan']) ?? 0;
  int get totalKeluarga => _int(j['total_keluarga']) ?? 0;
  int get keluargaTanpaKepala => _int(j['keluarga_tanpa_kepala']) ?? 0;
  int get jumlahDusun => _int(j['jumlah_dusun']) ?? 0;
  int get jumlahRw => _int(j['jumlah_rw']) ?? 0;
  int get jumlahRt => _int(j['jumlah_rt']) ?? 0;

  List<BarisStatistik> kategori(String kunci) {
    final peta = (j['kategori'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ((peta[kunci] as List?) ?? const [])
        .map((e) => BarisStatistik.dariJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  List<BarisStatistik> get peristiwaBulanIni =>
      ((j['peristiwa_bulan_ini'] as List?) ?? const [])
          .map(
            (e) => BarisStatistik.dariJson((e as Map).cast<String, dynamic>()),
          )
          .toList();

  List<BarisStatistik> get dataBelumLengkap =>
      ((j['data_belum_lengkap'] as List?) ?? const [])
          .map(
            (e) => BarisStatistik.dariJson((e as Map).cast<String, dynamic>()),
          )
          .toList();
}
