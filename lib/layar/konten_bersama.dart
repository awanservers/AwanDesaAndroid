import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';

/// Dialog konfirmasi hapus konten. True bila pengguna setuju.
Future<bool> dialogHapusKonten(
  BuildContext context, {
  required String judul,
  required String keterangan,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        Icons.delete_outline_rounded,
        color: Theme.of(context).colorScheme.error,
      ),
      title: Text(judul),
      content: Text(keterangan),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return hasil ?? false;
}

/// Pemilih foto konten: pratinjau foto baru/lama, tombol
/// kamera/galeri, dan hapus foto bila diperbolehkan.
class PemilihFotoKonten extends StatelessWidget {
  const PemilihFotoKonten({
    super.key,
    required this.keadaan,
    required this.fotoBaruPath,
    required this.fotoLamaUrl,
    required this.onPilih,
    this.onHapus,
    this.galat,
    this.tinggi = 200,
  });

  final KeadaanApp keadaan;
  final String? fotoBaruPath;
  final String? fotoLamaUrl;
  final ValueChanged<String> onPilih;

  /// Null = foto tidak boleh dikosongkan (galeri).
  final VoidCallback? onHapus;
  final String? galat;
  final double tinggi;

  Future<void> _pilih(ImageSource sumber) async {
    final berkas = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (berkas != null) onPilih(berkas.path);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final adaPratinjau = fotoBaruPath != null || fotoLamaUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (adaPratinjau) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: fotoBaruPath != null
                ? Image.file(
                    File(fotoBaruPath!),
                    height: tinggi,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : FotoPrivat(
                    keadaan: keadaan,
                    fotoUrl: fotoLamaUrl,
                    tinggi: tinggi,
                  ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pilih(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Kamera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pilih(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Galeri'),
              ),
            ),
            if (onHapus != null && adaPratinjau) ...[
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: 'Hapus foto',
                onPressed: onHapus,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ],
        ),
        if (galat != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              galat!,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ),
      ],
    );
  }
}

/// Kolom tanggal + jam konten (jam dinding Jakarta). Boleh
/// dikosongkan bila [bolehKosong]; galat server per kolom.
class KolomWaktuKonten extends StatelessWidget {
  const KolomWaktuKonten({
    super.key,
    required this.label,
    required this.nilai,
    required this.onChanged,
    this.galat,
    this.bolehKosong = false,
    this.petunjukKosong,
    this.aktif = true,
  });

  final String label;
  final DateTime? nilai;
  final ValueChanged<DateTime?> onChanged;
  final String? galat;
  final bool bolehKosong;
  final String? petunjukKosong;
  final bool aktif;

  Future<void> _pilih(BuildContext context) async {
    final sekarang = DateTime.now();
    final tanggal = await showDatePicker(
      context: context,
      initialDate: nilai ?? sekarang,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (tanggal == null || !context.mounted) return;
    final jam = await showTimePicker(
      context: context,
      initialTime: nilai == null
          ? TimeOfDay.fromDateTime(sekarang)
          : TimeOfDay.fromDateTime(nilai!),
    );
    if (jam == null) return;
    onChanged(
      DateTime(tanggal.year, tanggal.month, tanggal.day, jam.hour, jam.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aktif ? () => _pilih(context) : null,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: galat,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (bolehKosong && nilai != null && aktif)
                IconButton(
                  tooltip: 'Kosongkan $label',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.clear_rounded),
                ),
              const Icon(Icons.calendar_month_rounded),
              const SizedBox(width: 12),
            ],
          ),
        ),
        child: Text(
          nilai == null
              ? (petunjukKosong ?? 'Belum dipilih')
              : labelWaktuPilihan(nilai),
        ),
      ),
    );
  }
}

/// Isi artikel/pengumuman teks biasa: paragraf dipisah baris
/// kosong, **tebal** menjadi tebal, HTML mentah tidak pernah
/// menjadi markup (sama render publik panel).
class TeksIsiKonten extends StatelessWidget {
  const TeksIsiKonten(this.isi, {super.key});

  final String isi;

  @override
  Widget build(BuildContext context) {
    final gaya = Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55);
    final paragraf = isi
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (paragraf.isEmpty) {
      return Text('-', style: gaya);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paragraf.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Text.rich(TextSpan(children: _potongan(paragraf[i], gaya))),
        ],
      ],
    );
  }

  List<TextSpan> _potongan(String teks, TextStyle? gaya) {
    final hasil = <TextSpan>[];
    final pola = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
    var sisa = teks;
    while (true) {
      final cocok = pola.firstMatch(sisa);
      if (cocok == null) {
        if (sisa.isNotEmpty) hasil.add(TextSpan(text: sisa, style: gaya));
        break;
      }
      if (cocok.start > 0) {
        hasil.add(TextSpan(text: sisa.substring(0, cocok.start), style: gaya));
      }
      hasil.add(
        TextSpan(
          text: cocok.group(1),
          style: gaya?.copyWith(fontWeight: FontWeight.w800),
        ),
      );
      sisa = sisa.substring(cocok.end);
    }
    return hasil;
  }
}
