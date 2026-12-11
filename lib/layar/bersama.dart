import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import '../model_layanan.dart';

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

/// '1990-05-17' → '17 Mei 1990'. Kosong bila tidak dikenal.
String tanggalTampil(String? iso) {
  if (iso == null || iso.length < 10) return '-';
  final t = DateTime.tryParse(iso);
  if (t == null) return iso;
  return '${t.day} ${_bulan[t.month - 1]} ${t.year}';
}

String statusAktifLabel(String status) => switch (status) {
  'aktif' => 'Aktif',
  'meninggal' => 'Meninggal dunia',
  'pindah' => 'Pindah keluar',
  _ => status,
};

void tampilPesan(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
}

/// Tangani galat API di layar: 401 mengakhiri sesi, sisanya pesan.
Future<void> tanganiGalat(
  BuildContext context,
  KeadaanApp keadaan,
  GalatApi e,
) async {
  if (e.tokenTidakBerlaku) {
    await keadaan.sesiBerakhir();
    return;
  }
  if (context.mounted) tampilPesan(context, e.pesan);
}

class KeadaanMemuat extends StatelessWidget {
  const KeadaanMemuat({super.key, this.pesan = 'Memuat data desa…'});
  final String pesan;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(pesan),
      ],
    ),
  );
}

class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.judul,
    required this.keterangan,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 56, color: tema.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              keterangan,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KeadaanGagal extends StatelessWidget {
  const KeadaanGagal({super.key, required this.pesan, required this.cobaLagi});

  final String pesan;
  final VoidCallback cobaLagi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: tema.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: cobaLagi,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog konfirmasi kata sandi untuk aksi sensitif 🔒.
/// Mengembalikan true bila server membuka jendelanya.
Future<bool> dialogKonfirmasiSandi(
  BuildContext context,
  KeadaanApp keadaan,
) async {
  final kontrol = TextEditingController();
  String? galat;
  bool sibuk = false;
  final hasil = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        icon: const Icon(Icons.lock_rounded),
        title: const Text('Konfirmasi kata sandi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Aksi ini sensitif. Masukkan kata sandi akun Anda untuk '
              'melanjutkan. Konfirmasi berlaku 15 menit di HP ini.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: kontrol,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Kata sandi',
                errorText: galat,
              ),
              onSubmitted: (_) async {
                if (!sibuk) {
                  setState(() => sibuk = true);
                  try {
                    await keadaan.api.konfirmasiSandi(kontrol.text);
                    if (context.mounted) Navigator.pop(context, true);
                  } on GalatApi catch (e) {
                    setState(() {
                      sibuk = false;
                      galat = e.galatKolom('password') ?? e.pesan;
                    });
                  }
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: sibuk ? null : () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: sibuk
                ? null
                : () async {
                    setState(() {
                      sibuk = true;
                      galat = null;
                    });
                    try {
                      await keadaan.api.konfirmasiSandi(kontrol.text);
                      if (context.mounted) Navigator.pop(context, true);
                    } on GalatApi catch (e) {
                      setState(() {
                        sibuk = false;
                        galat = e.galatKolom('password') ?? e.pesan;
                      });
                    }
                  },
            child: Text(sibuk ? 'Memeriksa…' : 'Konfirmasi'),
          ),
        ],
      ),
    ),
  );
  return hasil ?? false;
}

/// Jalankan aksi sensitif: bila server menjawab 428, minta
/// konfirmasi sandi lalu ulangi aksinya sekali.
Future<T?> denganKonfirmasiSandi<T>(
  BuildContext context,
  KeadaanApp keadaan,
  Future<T> Function() aksi,
) async {
  try {
    return await aksi();
  } on GalatApi catch (e) {
    if (!e.butuhKonfirmasiSandi) rethrow;
    if (!context.mounted) return null;
    final ok = await dialogKonfirmasiSandi(context, keadaan);
    if (!ok) return null;
    return aksi();
  }
}

/// Dialog hapus beralasan (aturan panel: alasan wajib).
/// Mengembalikan alasan, atau null bila batal.
Future<String?> dialogAlasanHapus(
  BuildContext context, {
  required String judul,
  required String keterangan,
}) async {
  final kontrol = TextEditingController();
  String? galat;
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        icon: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: Text(judul),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(keterangan),
            const SizedBox(height: 16),
            TextField(
              controller: kontrol,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Alasan penghapusan',
                errorText: galat,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              if (kontrol.text.trim().length < 3) {
                setState(
                  () => galat = 'Alasan penghapusan minimal 3 karakter.',
                );
                return;
              }
              Navigator.pop(context, kontrol.text.trim());
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    ),
  );
}

/// Simpan berkas unduhan ke folder dokumen app, lalu tawarkan
/// Buka / Bagikan. Mengembalikan path berkas tersimpan.
Future<String> simpanBerkas(BerkasUnduhan berkas) async {
  final dasar = await getApplicationDocumentsDirectory();
  final folder = Directory('${dasar.path}/unduhan');
  await folder.create(recursive: true);
  final tujuan = File('${folder.path}/${berkas.nama}');
  await tujuan.writeAsBytes(berkas.bytes, flush: true);
  return tujuan.path;
}

Future<void> tawarkanBerkas(BuildContext context, BerkasUnduhan berkas) async {
  final path = await simpanBerkas(berkas);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_rounded, size: 36),
              title: Text(
                berkas.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${(berkas.bytes.length / 1024).toStringAsFixed(0)} KB · tersimpan di HP',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await SharePlus.instance.share(
                        ShareParams(files: [XFile(path)], text: berkas.nama),
                      );
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Bagikan'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      final hasil = await OpenFilex.open(path);
                      if (hasil.type != ResultType.done && context.mounted) {
                        tampilPesan(
                          context,
                          'Tidak ada aplikasi untuk membuka berkas ini. Gunakan Bagikan.',
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Buka'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dropdown pilihan kategori/wilayah dengan galat kolom server.
class PilihanDropdown extends StatelessWidget {
  const PilihanDropdown({
    super.key,
    required this.label,
    required this.nilai,
    required this.pilihan,
    required this.onChanged,
    this.galat,
    this.wajib = true,
  });

  final String label;
  final int? nilai;
  final List<Pilihan> pilihan;
  final ValueChanged<int?> onChanged;
  final String? galat;
  final bool wajib;

  @override
  Widget build(BuildContext context) {
    final ada = pilihan.any((p) => p.id == nilai);
    return DropdownButtonFormField<int?>(
      initialValue: ada ? nilai : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: galat),
      items: [
        if (!wajib)
          const DropdownMenuItem<int?>(value: null, child: Text('— Kosong —')),
        for (final p in pilihan)
          DropdownMenuItem<int?>(value: p.id, child: Text(p.nama)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Pemilih wilayah berjenjang dusun → RW → RT.
class PemilihWilayah extends StatelessWidget {
  const PemilihWilayah({
    super.key,
    required this.pohon,
    required this.dusunId,
    required this.rwId,
    required this.rtId,
    required this.onChanged,
    this.galatDusun,
    this.galatRw,
    this.galatRt,
    this.bolehKosong = false,
  });

  final List<WilayahDusun> pohon;
  final int? dusunId;
  final int? rwId;
  final int? rtId;
  final void Function(int? dusun, int? rw, int? rt) onChanged;
  final String? galatDusun;
  final String? galatRw;
  final String? galatRt;
  final bool bolehKosong;

  @override
  Widget build(BuildContext context) {
    final dusun = pohon.where((d) => d.id == dusunId).firstOrNull;
    final rw = dusun?.rw.where((r) => r.id == rwId).firstOrNull;
    return Column(
      children: [
        PilihanDropdown(
          label: 'Dusun',
          nilai: dusunId,
          wajib: !bolehKosong,
          galat: galatDusun,
          pilihan: pohon.map((d) => Pilihan(d.id, d.nama)).toList(),
          onChanged: (id) => onChanged(id, null, null),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PilihanDropdown(
                label: 'RW',
                nilai: rwId,
                wajib: !bolehKosong,
                galat: galatRw,
                pilihan: (dusun?.rw ?? const <WilayahRw>[])
                    .map((r) => Pilihan(r.id, 'RW ${r.nama}'))
                    .toList(),
                onChanged: (id) => onChanged(dusunId, id, null),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: PilihanDropdown(
                label: 'RT',
                nilai: rtId,
                wajib: !bolehKosong,
                galat: galatRt,
                pilihan: (rw?.rt ?? const <WilayahRt>[])
                    .map((t) => Pilihan(t.id, 'RT ${t.nama}'))
                    .toList(),
                onChanged: (id) => onChanged(dusunId, rwId, id),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Baris label–nilai di halaman detail.
class BarisDetail extends StatelessWidget {
  const BarisDetail(this.label, this.nilai, {super.key});

  final String label;
  final String? nilai;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              (nilai == null || nilai!.isEmpty) ? '-' : nilai!,
              style: tema.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul kelompok di formulir/detail.
class JudulKelompok extends StatelessWidget {
  const JudulKelompok(this.teks, {super.key});
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(
      teks,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

/// Dropdown pilihan slug server ({nilai, label}) + galat kolom.
class PilihanTeksDropdown extends StatelessWidget {
  const PilihanTeksDropdown({
    super.key,
    required this.label,
    required this.nilai,
    required this.pilihan,
    required this.onChanged,
    this.galat,
    this.wajib = true,
    this.labelKosong = '— Semua —',
  });

  final String label;
  final String? nilai;
  final List<PilihanTeks> pilihan;
  final ValueChanged<String?> onChanged;
  final String? galat;
  final bool wajib;
  final String labelKosong;

  @override
  Widget build(BuildContext context) {
    final ada = pilihan.any((p) => p.nilai == nilai);
    return DropdownButtonFormField<String?>(
      initialValue: ada ? nilai : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: galat),
      items: [
        if (!wajib)
          DropdownMenuItem<String?>(value: null, child: Text(labelKosong)),
        for (final p in pilihan)
          DropdownMenuItem<String?>(value: p.nilai, child: Text(p.label)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Foto privat berizin: URL relatif API + header Bearer token.
/// Gagal muat tampil ikon, bukan kotak rusak.
class FotoPrivat extends StatelessWidget {
  const FotoPrivat({
    super.key,
    required this.keadaan,
    required this.fotoUrl,
    this.tinggi = 220,
    this.ikon = Icons.image_outlined,
  });

  final KeadaanApp keadaan;
  final String? fotoUrl;
  final double tinggi;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final url = fotoUrl;
    Widget kosong() => Container(
      height: tinggi,
      width: double.infinity,
      color: tema.colorScheme.primary.withValues(alpha: 0.08),
      child: Icon(ikon, size: 56, color: tema.colorScheme.outline),
    );
    if (url == null) return kosong();
    final penuh = url.startsWith('http')
        ? url
        : '${keadaan.alamatDesa ?? ''}$url';
    return Image.network(
      penuh,
      height: tinggi,
      width: double.infinity,
      fit: BoxFit.cover,
      headers: {
        if (keadaan.api.token != null)
          'Authorization': 'Bearer ${keadaan.api.token}',
      },
      loadingBuilder: (context, anak, progres) => progres == null
          ? anak
          : SizedBox(
              height: tinggi,
              child: const Center(child: CircularProgressIndicator()),
            ),
      errorBuilder: (context, _, _) => kosong(),
    );
  }
}

/// Lencana status kecil berwarna (baru/diproses/dipinjau dsb).
class Lencana extends StatelessWidget {
  const Lencana(this.teks, {super.key, required this.warna});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: warna.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      teks,
      style: TextStyle(color: warna, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}
