import 'package:material_ui/material_ui.dart';

/// Definisi modul scope app (kontrak: kelola penuh + info saja).
/// Menu tampil hanya bila akun punya izin lihat modul itu.
class ModulDesa {
  const ModulDesa({
    required this.kunci,
    required this.label,
    required this.ikon,
    required this.izinLihat,
    required this.keterangan,
    this.warna = const Color(0xFF0A5CAB),
  });

  final String kunci;
  final String label;
  final IconData ikon;
  final String? izinLihat; // null = selalu tampil (Profil)
  final String keterangan;
  final Color warna;
}

const daftarModul = <ModulDesa>[
  ModulDesa(
    kunci: 'penduduk',
    label: 'Penduduk',
    ikon: Icons.people_alt_rounded,
    izinLihat: 'penduduk.lihat',
    keterangan: 'Data warga, peristiwa, cetak dan ekspor.',
    warna: Color(0xFF0A5CAB),
  ),
  ModulDesa(
    kunci: 'keluarga',
    label: 'Keluarga',
    ikon: Icons.family_restroom_rounded,
    izinLihat: 'keluarga.lihat',
    keterangan: 'Kartu keluarga dan anggotanya.',
    warna: Color(0xFF0E7CC4),
  ),
  ModulDesa(
    kunci: 'surat',
    label: 'Surat',
    ikon: Icons.markunread_mailbox_rounded,
    izinLihat: 'surat.lihat',
    keterangan: 'Buat, pratinjau, cetak, dan arsip surat.',
    warna: Color(0xFF0E9F8A),
  ),
  ModulDesa(
    kunci: 'konten',
    label: 'Konten',
    ikon: Icons.article_rounded,
    izinLihat: 'konten.lihat',
    keterangan: 'Artikel, galeri, agenda, pengumuman, sambutan.',
    warna: Color(0xFF6C5CE7),
  ),
  ModulDesa(
    kunci: 'pengaduan',
    label: 'Pengaduan',
    ikon: Icons.campaign_rounded,
    izinLihat: 'pengaduan.lihat',
    keterangan: 'Pengaduan warga dari website desa.',
    warna: Color(0xFFE67E22),
  ),
  ModulDesa(
    kunci: 'inventaris',
    label: 'Inventaris',
    ikon: Icons.inventory_2_rounded,
    izinLihat: 'inventaris.lihat',
    keterangan: 'Aset desa, label QR, pinjam dan kembali.',
    warna: Color(0xFF2E7D5B),
  ),
  ModulDesa(
    kunci: 'perangkat',
    label: 'Perangkat Desa',
    ikon: Icons.badge_rounded,
    izinLihat: 'perangkat.lihat',
    keterangan: 'Info perangkat desa (hanya lihat).',
    warna: Color(0xFF5B7C99),
  ),
  ModulDesa(
    kunci: 'statistik',
    label: 'Statistik',
    ikon: Icons.bar_chart_rounded,
    izinLihat: 'statistik.lihat',
    keterangan: 'Angka kependudukan desa (hanya lihat).',
    warna: Color(0xFF00838F),
  ),
  ModulDesa(
    kunci: 'profil',
    label: 'Profil',
    ikon: Icons.person_rounded,
    izinLihat: null,
    keterangan: 'Akun, tema, perangkat terhubung, keluar.',
    warna: Color(0xFF455A64),
  ),
];

List<ModulDesa> modulUntukIzin(List<String> izin) => daftarModul
    .where((m) => m.izinLihat == null || izin.contains(m.izinLihat))
    .toList();

ModulDesa modulDariKunci(String kunci) =>
    daftarModul.firstWhere((m) => m.kunci == kunci);
