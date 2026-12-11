/// Model data API AwanDesa (kontrak §2–§3).
class IdentitasDesa {
  const IdentitasDesa({
    required this.namaDesa,
    this.kecamatan,
    this.kabupaten,
    this.provinsi,
    this.logoUrl,
    this.versiWebapp,
    this.versiApi,
    this.versiAppMinimum,
  });

  final String namaDesa;
  final String? kecamatan;
  final String? kabupaten;
  final String? provinsi;
  final String? logoUrl;
  final String? versiWebapp;
  final String? versiApi;
  final String? versiAppMinimum;

  String get wilayah => [
        if (kecamatan != null && kecamatan!.isNotEmpty) 'Kec. $kecamatan',
        if (kabupaten != null && kabupaten!.isNotEmpty) 'Kab. $kabupaten',
        if (provinsi != null && provinsi!.isNotEmpty) provinsi!,
      ].join(', ');

  factory IdentitasDesa.dariJson(Map<String, dynamic> j) => IdentitasDesa(
        namaDesa: (j['nama_desa'] as String?)?.trim().isNotEmpty == true
            ? j['nama_desa'] as String
            : 'Desa',
        kecamatan: j['kecamatan'] as String?,
        kabupaten: j['kabupaten'] as String?,
        provinsi: j['provinsi'] as String?,
        logoUrl: j['logo_url'] as String?,
        versiWebapp: j['versi_webapp'] as String?,
        versiApi: j['versi_api'] as String?,
        versiAppMinimum: j['versi_app_minimum'] as String?,
      );

  Map<String, dynamic> keJson() => {
        'nama_desa': namaDesa,
        'kecamatan': kecamatan,
        'kabupaten': kabupaten,
        'provinsi': provinsi,
        'logo_url': logoUrl,
        'versi_webapp': versiWebapp,
        'versi_api': versiApi,
        'versi_app_minimum': versiAppMinimum,
      };
}

class ProfilAkun {
  const ProfilAkun({
    required this.id,
    required this.nama,
    required this.username,
    this.email,
    this.peranLabel,
    this.tema,
  });

  final int id;
  final String nama;
  final String username;
  final String? email;
  final String? peranLabel;
  final String? tema;

  String get inisial {
    final kata = nama.trim().split(RegExp(r'\s+'));
    return kata.take(2).map((k) => k.isEmpty ? '' : k[0].toUpperCase()).join();
  }

  factory ProfilAkun.dariJson(Map<String, dynamic> j) => ProfilAkun(
        id: (j['id'] as num?)?.toInt() ?? 0,
        nama: j['name'] as String? ?? '',
        username: j['username'] as String? ?? '',
        email: j['email'] as String?,
        peranLabel: j['peran_label'] as String?,
        tema: j['tema'] as String?,
      );
}

/// Hasil login / GET /auth/saya.
class SesiAkun {
  const SesiAkun({
    required this.profil,
    required this.izin,
    required this.identitas,
    this.token,
  });

  final ProfilAkun profil;
  final List<String> izin;
  final IdentitasDesa identitas;
  final String? token;

  bool punyaIzin(String izin) => this.izin.contains(izin);

  factory SesiAkun.dariJson(Map<String, dynamic> j) => SesiAkun(
        profil: ProfilAkun.dariJson(
            (j['profil'] as Map?)?.cast<String, dynamic>() ?? const {}),
        izin: ((j['izin'] as List?) ?? const []).map((e) => '$e').toList(),
        identitas: IdentitasDesa.dariJson(
            (j['identitas'] as Map?)?.cast<String, dynamic>() ?? const {}),
        token: j['token'] as String?,
      );
}

class TokenPerangkat {
  const TokenPerangkat({
    required this.id,
    required this.namaPerangkat,
    this.dibuatPada,
    this.terakhirDipakaiPada,
    this.perangkatIni = false,
  });

  final int id;
  final String namaPerangkat;
  final String? dibuatPada;
  final String? terakhirDipakaiPada;
  final bool perangkatIni;

  factory TokenPerangkat.dariJson(Map<String, dynamic> j) => TokenPerangkat(
        id: (j['id'] as num?)?.toInt() ?? 0,
        namaPerangkat: j['nama_perangkat'] as String? ?? 'Perangkat',
        dibuatPada: j['dibuat_pada'] as String?,
        terakhirDipakaiPada: j['terakhir_dipakai_pada'] as String?,
        perangkatIni: j['perangkat_ini'] == true,
      );
}

class ItemNotifikasi {
  const ItemNotifikasi({
    required this.jenis,
    required this.judul,
    required this.keterangan,
  });

  final String jenis;
  final String judul;
  final String keterangan;

  factory ItemNotifikasi.dariJson(Map<String, dynamic> j) => ItemNotifikasi(
        jenis: j['jenis'] as String? ?? '',
        judul: j['judul'] as String? ?? '',
        keterangan: j['keterangan'] as String? ?? '',
      );
}
