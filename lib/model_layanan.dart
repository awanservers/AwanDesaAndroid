// Model Pengaduan + Inventaris (kontrak §5.7, §5.8).
// Bentuk JSON persis balasan PengaduanService/InventarisService panel.

int? _int(dynamic v) => (v as num?)?.toInt();
String? _teks(dynamic v) => v is String && v.isNotEmpty ? v : null;
bool _bool(dynamic v) => v == true || v == 1;

/// Pilihan slug => label dari server ({nilai, label}).
class PilihanTeks {
  const PilihanTeks(this.nilai, this.label);

  final String nilai;
  final String label;

  factory PilihanTeks.dariJson(Map<String, dynamic> j) =>
      PilihanTeks(j['nilai'] as String? ?? '', j['label'] as String? ?? '');

  static List<PilihanTeks> daftar(dynamic v) => ((v as List?) ?? const [])
      .map((e) => PilihanTeks.dariJson((e as Map).cast<String, dynamic>()))
      .toList();
}

// --- Pengaduan ---

/// Kategori pengaduan panel (Pengaduan::KATEGORI) untuk filter;
/// daftar API tidak membawa pilihan kategori.
const kategoriPengaduan = <PilihanTeks>[
  PilihanTeks('infrastruktur', 'Infrastruktur'),
  PilihanTeks('kebersihan', 'Kebersihan'),
  PilihanTeks('keamanan', 'Keamanan'),
  PilihanTeks('pelayanan', 'Pelayanan'),
  PilihanTeks('lainnya', 'Lainnya'),
];

const statusPengaduan = <PilihanTeks>[
  PilihanTeks('baru', 'Baru'),
  PilihanTeks('diproses', 'Diproses'),
  PilihanTeks('selesai', 'Selesai'),
];

/// Baris daftar pengaduan: tanpa HP, isi, catatan internal.
class BarisPengaduan {
  const BarisPengaduan({
    required this.id,
    required this.judul,
    required this.nama,
    this.kategori,
    this.kategoriLabel,
    this.status = 'baru',
    this.statusLabel,
    this.adaFoto = false,
    this.dibuatPada,
  });

  final int id;
  final String judul;
  final String nama;
  final String? kategori;
  final String? kategoriLabel;
  final String status;
  final String? statusLabel;
  final bool adaFoto;
  final String? dibuatPada;

  factory BarisPengaduan.dariJson(Map<String, dynamic> j) => BarisPengaduan(
    id: _int(j['id']) ?? 0,
    judul: j['judul'] as String? ?? '',
    nama: j['nama'] as String? ?? '',
    kategori: _teks(j['kategori']),
    kategoriLabel: _teks(j['kategori_label']),
    status: j['status'] as String? ?? 'baru',
    statusLabel: _teks(j['status_label']),
    adaFoto: _bool(j['ada_foto']),
    dibuatPada: _teks(j['created_at']),
  );
}

/// Detail pengaduan: satu-satunya tempat HP + isi tampil.
class DetailPengaduan {
  const DetailPengaduan(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get nama => j['nama'] as String? ?? '';
  String? get hp => _teks(j['hp']);
  String? get tautanTel => _teks(j['tautan_tel']);
  String? get tautanWa => _teks(j['tautan_wa']);
  String? get kategoriLabel => _teks(j['kategori_label']);
  String get judul => j['judul'] as String? ?? '';
  String? get isi => _teks(j['isi']);
  String get status => j['status'] as String? ?? 'baru';
  String? get statusLabel => _teks(j['status_label']);
  String? get catatanInternal => _teks(j['catatan_internal']);
  bool get adaFoto => _bool(j['ada_foto']);
  String? get fotoUrl => _teks(j['foto_url']);
  String? get dibuatPada => _teks(j['created_at']);
  String? get diubahPada => _teks(j['updated_at']);
  List<PilihanTeks> get statusPilihan =>
      PilihanTeks.daftar(j['status_pilihan']);
}

// --- Inventaris ---

/// Kategori aset resmi panel (AsetDesa::KATEGORI) untuk filter;
/// daftar API tidak membawa pilihan. Detail membawa pilihannya.
const kategoriAset = <PilihanTeks>[
  PilihanTeks('tanah', 'Tanah'),
  PilihanTeks('peralatan_mesin', 'Peralatan dan Mesin'),
  PilihanTeks('gedung_bangunan', 'Gedung dan Bangunan'),
  PilihanTeks('jalan_irigasi_jaringan', 'Jalan, Irigasi dan Jaringan'),
  PilihanTeks('aset_tetap_lainnya', 'Aset Tetap Lainnya'),
  PilihanTeks('konstruksi_dalam_pengerjaan', 'Konstruksi dalam Pengerjaan'),
];

const kondisiAset = <PilihanTeks>[
  PilihanTeks('baik', 'Baik'),
  PilihanTeks('rusak_ringan', 'Rusak ringan'),
  PilihanTeks('rusak_berat', 'Rusak berat'),
];

/// Status filter daftar inventaris panel.
const statusFilterAset = <PilihanTeks>[
  PilihanTeks('aktif', 'Aktif'),
  PilihanTeks('dipinjam', 'Dipinjam'),
  PilihanTeks('dihapuskan', 'Dihapuskan'),
  PilihanTeks('semua', 'Semua status'),
];

/// Kategori yang selalu satuan (AsetDesa::KATEGORI_TERKUNCI_SATUAN).
const kategoriTerkunciSatuan = {
  'tanah',
  'gedung_bangunan',
  'jalan_irigasi_jaringan',
  'konstruksi_dalam_pengerjaan',
};

bool asetSatuan(String? kategori, String? pencatatan) =>
    pencatatan != 'massal' || kategoriTerkunciSatuan.contains(kategori);

/// Baris daftar aset: tanpa nilai perolehan.
class BarisAset {
  const BarisAset(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get kode => j['kode'] as String? ?? '';
  String get nama => j['nama'] as String? ?? '';
  String? get kategori => _teks(j['kategori']);
  String? get kategoriLabel => _teks(j['kategori_label']);
  String? get pencatatan => _teks(j['pencatatan']);
  String? get pencatatanLabel => _teks(j['pencatatan_label']);
  int get jumlah => _int(j['jumlah']) ?? 0;
  String? get satuan => _teks(j['satuan']);
  String? get kondisi => _teks(j['kondisi']);
  String? get kondisiLabel => _teks(j['kondisi_label']);
  String? get lokasi => _teks(j['lokasi']);
  String get status => j['status'] as String? ?? 'aktif';
  String? get statusLabel => _teks(j['status_label']);
  bool get dipinjam => _bool(j['dipinjam']);
  int get jumlahDipinjam => _int(j['jumlah_dipinjam']) ?? 0;
  int get jumlahTersedia => _int(j['jumlah_tersedia']) ?? 0;
  List<String> get peminjamAktif =>
      ((j['peminjam_aktif'] as List?) ?? const []).map((e) => '$e').toList();
  bool get pinjamTerlambat => _bool(j['pinjam_terlambat']);
  bool get adaFoto => _bool(j['ada_foto']);
  String? get fotoUrl => _teks(j['foto_url']);
  bool get dihapuskan => status == 'dihapuskan';
}

/// Satu baris riwayat peminjaman di detail aset.
class Peminjaman {
  const Peminjaman(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get namaPeminjam => j['nama_peminjam'] as String? ?? '';
  String? get nomorHp => _teks(j['nomor_hp']);
  int get jumlah => _int(j['jumlah']) ?? 1;
  String? get tanggalPinjam => _teks(j['tanggal_pinjam']);
  String? get tanggalRencanaKembali => _teks(j['tanggal_rencana_kembali']);
  String? get tanggalKembali => _teks(j['tanggal_kembali']);
  String? get kondisiKembali => _teks(j['kondisi_kembali']);
  String? get kondisiKembaliLabel => _teks(j['kondisi_kembali_label']);
  String? get keperluan => _teks(j['keperluan']);
  String? get catatanKembali => _teks(j['catatan_kembali']);
  bool get masihDipinjam => _bool(j['masih_dipinjam']);
  bool get terlambat => _bool(j['terlambat']);
}

/// Detail aset + riwayat peminjaman + pilihan formulir.
/// Balasan aksi tulis tanpa izin lihat hanya {id,kode,nama,status}.
class DetailAset extends BarisAset {
  const DetailAset(super.j);

  int? get nilaiPerolehan => _int(j['nilai_perolehan']);
  String? get penanggungJawab => _teks(j['penanggung_jawab']);
  int? get tahunPerolehan => _int(j['tahun_perolehan']);
  String? get sumberPerolehan => _teks(j['sumber_perolehan']);
  String? get keterangan => _teks(j['keterangan']);
  String? get alasanPenghapusan => _teks(j['alasan_penghapusan']);
  String? get tanggalPenghapusan => _teks(j['tanggal_penghapusan']);
  List<Peminjaman> get peminjaman => ((j['peminjaman'] as List?) ?? const [])
      .map((e) => Peminjaman((e as Map).cast<String, dynamic>()))
      .toList();
  List<PilihanTeks> get kategoriPilihan =>
      PilihanTeks.daftar(j['kategori_pilihan']);
  List<PilihanTeks> get pencatatanPilihan =>
      PilihanTeks.daftar(j['pencatatan_pilihan']);
  List<PilihanTeks> get kondisiPilihan =>
      PilihanTeks.daftar(j['kondisi_pilihan']);

  /// Nilai perolehan per unit untuk massal, total untuk satuan;
  /// ditampilkan biasa, tidak dibesarkan/ditebalkan.
  String get nilaiTampil {
    final nilai = nilaiPerolehan;
    if (nilai == null) return '-';
    final rupiah = 'Rp${_ribuan(nilai)}';
    return pencatatan == 'massal' && jumlah > 1
        ? '$rupiah per ${satuan ?? 'unit'}'
        : rupiah;
  }

  static String _ribuan(int nilai) {
    final teks = nilai.abs().toString();
    final hasil = StringBuffer(nilai < 0 ? '-' : '');
    for (var i = 0; i < teks.length; i++) {
      if (i > 0 && (teks.length - i) % 3 == 0) hasil.write('.');
      hasil.write(teks[i]);
    }
    return hasil.toString();
  }
}
