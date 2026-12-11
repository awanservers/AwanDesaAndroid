// Model Penduduk + Keluarga (kontrak §5.2, §5.3, §6).
// Bentuk JSON persis balasan PendudukService/KeluargaService panel.

int? _int(dynamic v) => (v as num?)?.toInt();
String? _teks(dynamic v) => v is String && v.isNotEmpty ? v : null;
bool _bool(dynamic v) => v == true || v == 1;

/// Satu halaman daftar berpaginasi (amplop meta kontrak §3).
class Halaman<T> {
  const Halaman({
    required this.items,
    required this.halaman,
    required this.total,
    required this.halamanTerakhir,
  });

  final List<T> items;
  final int halaman;
  final int total;
  final int halamanTerakhir;

  bool get adaLagi => halaman < halamanTerakhir;
}

class BarisPenduduk {
  const BarisPenduduk({
    required this.id,
    required this.nama,
    this.nikMasked,
    this.jenisKelamin,
    this.tanggalLahir,
    this.hubunganKeluarga,
    this.statusDomisili,
    this.statusAktif = 'aktif',
    this.domisiliLuar = false,
    this.dusun,
    this.rw,
    this.rt,
    this.versi = 1,
    this.adaFoto = false,
  });

  final int id;
  final String nama;
  final String? nikMasked;
  final String? jenisKelamin;
  final String? tanggalLahir;
  final String? hubunganKeluarga;
  final String? statusDomisili;
  final String statusAktif;
  final bool domisiliLuar;
  final String? dusun;
  final String? rw;
  final String? rt;
  final int versi;
  final bool adaFoto;

  String get inisial {
    final kata = nama.trim().split(RegExp(r'\s+'));
    return kata.take(2).map((k) => k.isEmpty ? '' : k[0].toUpperCase()).join();
  }

  String get wilayah => [
    dusun,
    if (rw != null) 'RW $rw',
    if (rt != null) 'RT $rt',
  ].whereType<String>().join(' · ');

  factory BarisPenduduk.dariJson(Map<String, dynamic> j) => BarisPenduduk(
    id: _int(j['id']) ?? 0,
    nama: j['nama'] as String? ?? '',
    nikMasked: _teks(j['nik_masked']),
    jenisKelamin: _teks(j['jenis_kelamin']),
    tanggalLahir: _teks(j['tanggal_lahir']),
    hubunganKeluarga: _teks(j['hubungan_keluarga']),
    statusDomisili: _teks(j['status_domisili']),
    statusAktif: j['status_aktif'] as String? ?? 'aktif',
    domisiliLuar: _bool(j['domisili_luar']),
    dusun: _teks(j['dusun']),
    rw: _teks(j['rw']),
    rt: _teks(j['rt']),
    versi: _int(j['versi']) ?? 1,
    adaFoto: _bool(j['ada_foto']),
  );
}

/// Detail penduduk: satu-satunya tempat NIK/KK utuh tampil.
class DetailPenduduk {
  const DetailPenduduk(this.j);

  final Map<String, dynamic> j;

  int get id => _int(j['id']) ?? 0;
  String get nama => j['nama'] as String? ?? '';
  String? get nik => _teks(j['nik']);
  String? get nikMasked => _teks(j['nik_masked']);
  String? get nomorKk => _teks(j['nomor_kk']);
  String? get jenisKelamin => _teks(j['jenis_kelamin']);
  String? get tempatLahir => _teks(j['tempat_lahir']);
  String? get tanggalLahir => _teks(j['tanggal_lahir']);
  String get statusAktif => j['status_aktif'] as String? ?? 'aktif';
  int get versi => _int(j['versi']) ?? 1;
  int? get keluargaId => _int(j['keluarga_id']);
  String? get fotoUrl => _teks(j['foto_url']);
  bool get domisiliLuar => _bool(j['domisili_luar']);
  bool get punyaKtp => _bool(j['punya_ktp']);
  bool get punyaKk => _bool(j['punya_kk']);

  String? teks(String kunci) => _teks(j[kunci]);
  int? angka(String kunci) => _int(j[kunci]);

  Map<String, dynamic>? get keluargaTerpilih =>
      (j['keluarga_terpilih'] as Map?)?.cast<String, dynamic>();

  String get wilayah => [
    _teks(j['dusun']),
    if (_teks(j['rw']) != null) 'RW ${j['rw']}',
    if (_teks(j['rt']) != null) 'RT ${j['rt']}',
  ].whereType<String>().join(' · ');
}

class Peristiwa {
  const Peristiwa({
    required this.id,
    required this.jenis,
    required this.label,
    required this.tanggal,
    this.keterangan,
    this.data,
    this.dicatatOleh,
    this.alasanKoreksi,
    this.dibatalkan = false,
    this.versi = 1,
  });

  final int id;
  final String jenis;
  final String label;
  final String tanggal;
  final String? keterangan;
  final Map<String, dynamic>? data;
  final String? dicatatOleh;
  final String? alasanKoreksi;
  final bool dibatalkan;
  final int versi;

  factory Peristiwa.dariJson(Map<String, dynamic> j) => Peristiwa(
    id: _int(j['id']) ?? 0,
    jenis: j['jenis'] as String? ?? '',
    label: j['label'] as String? ?? '',
    tanggal: j['tanggal'] as String? ?? '',
    keterangan: _teks(j['keterangan']),
    data: (j['data'] as Map?)?.cast<String, dynamic>(),
    dicatatOleh: _teks(j['dicatat_oleh']),
    alasanKoreksi: _teks(j['alasan_koreksi']),
    dibatalkan: _bool(j['dibatalkan']),
    versi: _int(j['versi']) ?? 1,
  );
}

/// Balasan GET /penduduk/{id}/peristiwa.
class RiwayatPeristiwa {
  const RiwayatPeristiwa({
    required this.nama,
    required this.statusAktif,
    required this.versiPenduduk,
    required this.riwayat,
    this.sudahLahir = false,
    this.adalahKepala = false,
    this.calonPengganti = const [],
  });

  final String nama;
  final String statusAktif;
  final int versiPenduduk;
  final List<Peristiwa> riwayat;
  final bool sudahLahir;
  final bool adalahKepala;
  final List<({int id, String nama})> calonPengganti;

  factory RiwayatPeristiwa.dariJson(Map<String, dynamic> j) {
    final p = (j['penduduk'] as Map?)?.cast<String, dynamic>() ?? const {};
    return RiwayatPeristiwa(
      nama: p['nama'] as String? ?? '',
      statusAktif: p['status_aktif'] as String? ?? 'aktif',
      versiPenduduk: _int(p['versi']) ?? 1,
      riwayat: ((j['riwayat'] as List?) ?? const [])
          .map((e) => Peristiwa.dariJson((e as Map).cast<String, dynamic>()))
          .toList(),
      sudahLahir: _bool(j['sudah_lahir']),
      adalahKepala: _bool(j['adalah_kepala']),
      calonPengganti: ((j['calon_pengganti'] as List?) ?? const []).map((e) {
        final m = (e as Map).cast<String, dynamic>();
        return (id: _int(m['id']) ?? 0, nama: m['nama'] as String? ?? '');
      }).toList(),
    );
  }
}

/// Ringkasan keluarga untuk autocomplete formulir penduduk.
class PilihanKeluarga {
  const PilihanKeluarga({
    required this.id,
    this.nomorKkMasked,
    this.kepala,
    this.alamat,
    this.dusunId,
    this.rwId,
    this.rtId,
    this.dusun,
    this.rw,
    this.rt,
    this.domisiliLuar = false,
  });

  final int id;
  final String? nomorKkMasked;
  final String? kepala;
  final String? alamat;
  final int? dusunId;
  final int? rwId;
  final int? rtId;
  final String? dusun;
  final String? rw;
  final String? rt;
  final bool domisiliLuar;

  String get label =>
      '${kepala ?? 'Tanpa kepala'} · KK ${nomorKkMasked ?? '-'}';

  factory PilihanKeluarga.dariJson(Map<String, dynamic> j) => PilihanKeluarga(
    id: _int(j['id']) ?? 0,
    nomorKkMasked: _teks(j['nomor_kk_masked']),
    kepala: _teks(j['kepala']),
    alamat: _teks(j['alamat']),
    dusunId: _int(j['dusun_id']),
    rwId: _int(j['rw_id']),
    rtId: _int(j['rt_id']),
    dusun: _teks(j['dusun']),
    rw: _teks(j['rw']),
    rt: _teks(j['rt']),
    domisiliLuar: _bool(j['domisili_luar']),
  );
}

class BarisKeluarga {
  const BarisKeluarga({
    required this.id,
    this.nomorKkMasked,
    this.kepala,
    this.alamat,
    this.jumlahAnggota = 0,
    this.domisiliLuar = false,
    this.dusun,
    this.rw,
    this.rt,
    this.dusunId,
    this.rwId,
    this.rtId,
    this.tanpaKepalaSejak,
    this.versi = 1,
  });

  final int id;
  final String? nomorKkMasked;
  final String? kepala;
  final String? alamat;
  final int jumlahAnggota;
  final bool domisiliLuar;
  final String? dusun;
  final String? rw;
  final String? rt;
  final int? dusunId;
  final int? rwId;
  final int? rtId;
  final String? tanpaKepalaSejak;
  final int versi;

  String get wilayah => [
    dusun,
    if (rw != null) 'RW $rw',
    if (rt != null) 'RT $rt',
  ].whereType<String>().join(' · ');

  factory BarisKeluarga.dariJson(Map<String, dynamic> j) => BarisKeluarga(
    id: _int(j['id']) ?? 0,
    nomorKkMasked: _teks(j['nomor_kk_masked']),
    kepala: _teks(j['kepala']),
    alamat: _teks(j['alamat']),
    jumlahAnggota: _int(j['jumlah_anggota']) ?? 0,
    domisiliLuar: _bool(j['domisili_luar']),
    dusun: _teks(j['dusun']),
    rw: _teks(j['rw']),
    rt: _teks(j['rt']),
    dusunId: _int(j['dusun_id']),
    rwId: _int(j['rw_id']),
    rtId: _int(j['rt_id']),
    tanpaKepalaSejak: _teks(j['tanpa_kepala_sejak']),
    versi: _int(j['versi']) ?? 1,
  );
}

class AnggotaKeluarga {
  const AnggotaKeluarga({
    required this.id,
    required this.nama,
    this.nikMasked,
    this.hubunganKeluarga,
    this.statusAktif = 'aktif',
    this.kepala = false,
  });

  final int id;
  final String nama;
  final String? nikMasked;
  final String? hubunganKeluarga;
  final String statusAktif;
  final bool kepala;

  factory AnggotaKeluarga.dariJson(Map<String, dynamic> j) => AnggotaKeluarga(
    id: _int(j['id']) ?? 0,
    nama: j['nama'] as String? ?? '',
    nikMasked: _teks(j['nik_masked']),
    hubunganKeluarga: _teks(j['hubungan_keluarga']),
    statusAktif: j['status_aktif'] as String? ?? 'aktif',
    kepala: _bool(j['kepala']),
  );
}

/// Detail keluarga: KK utuh hanya di sini, kepala anggota pertama.
class DetailKeluarga {
  const DetailKeluarga({
    required this.baris,
    this.nomorKk,
    this.kepalaKeluargaId,
    this.anggota = const [],
  });

  final BarisKeluarga baris;
  final String? nomorKk;
  final int? kepalaKeluargaId;
  final List<AnggotaKeluarga> anggota;

  factory DetailKeluarga.dariJson(Map<String, dynamic> j) => DetailKeluarga(
    baris: BarisKeluarga.dariJson(j),
    nomorKk: _teks(j['nomor_kk']),
    kepalaKeluargaId: _int(j['kepala_keluarga_id']),
    anggota: ((j['anggota'] as List?) ?? const [])
        .map(
          (e) => AnggotaKeluarga.dariJson((e as Map).cast<String, dynamic>()),
        )
        .toList(),
  );
}

/// Calon anggota dari autocomplete keluarga.
class CalonAnggota {
  const CalonAnggota({
    required this.id,
    required this.nama,
    this.nikMasked,
    this.sudahAnggota = false,
  });

  final int id;
  final String nama;
  final String? nikMasked;
  final bool sudahAnggota;

  factory CalonAnggota.dariJson(Map<String, dynamic> j) => CalonAnggota(
    id: _int(j['id']) ?? 0,
    nama: j['nama'] as String? ?? '',
    nikMasked: _teks(j['nik_masked']),
    sudahAnggota: _bool(j['anggota']),
  );
}

/// Satu pilihan kategori master aktif.
class Pilihan {
  const Pilihan(this.id, this.nama);
  final int id;
  final String nama;
}

/// Pohon wilayah dusun → RW → RT (kontrak §5.10).
class WilayahRt {
  const WilayahRt(this.id, this.nama);
  final int id;
  final String nama;
}

class WilayahRw {
  const WilayahRw(this.id, this.nama, this.rt);
  final int id;
  final String nama;
  final List<WilayahRt> rt;
}

class WilayahDusun {
  const WilayahDusun(this.id, this.nama, this.rw);
  final int id;
  final String nama;
  final List<WilayahRw> rw;

  factory WilayahDusun.dariJson(Map<String, dynamic> j) => WilayahDusun(
    _int(j['id']) ?? 0,
    j['nama'] as String? ?? '',
    ((j['rw'] as List?) ?? const []).map((e) {
      final rw = (e as Map).cast<String, dynamic>();
      return WilayahRw(
        _int(rw['id']) ?? 0,
        rw['nama'] as String? ?? '',
        ((rw['rt'] as List?) ?? const []).map((t) {
          final rt = (t as Map).cast<String, dynamic>();
          return WilayahRt(_int(rt['id']) ?? 0, rt['nama'] as String? ?? '');
        }).toList(),
      );
    }).toList(),
  );
}

/// Berkas unduhan (PDF/CSV) dari server.
class BerkasUnduhan {
  const BerkasUnduhan(this.nama, this.bytes);
  final String nama;
  final List<int> bytes;
}
