import 'package:material_ui/material_ui.dart';

import '../model_surat.dart';

/// Satu blok isi surat hasil urai isi_html server:
/// paragraf biasa atau tabel identitas label–nilai.
sealed class BlokIsiSurat {
  const BlokIsiSurat();
}

class BlokParagraf extends BlokIsiSurat {
  const BlokParagraf(this.teks);
  final String teks;
}

class BlokTabelIdentitas extends BlokIsiSurat {
  const BlokTabelIdentitas(this.baris);
  final List<({String label, String nilai})> baris;
}

String _lepasEntitas(String s) => s
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&')
    .replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.parse(m.group(1)!)),
    );

String _teksPolos(String html) => _lepasEntitas(
  html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), ''),
).trim();

/// Urai isi_html render server (<p>, <br>, tabel identitas)
/// menjadi blok yang bisa ditampilkan native. Isi sudah
/// di-escape server; di sini hanya teks yang diambil.
List<BlokIsiSurat> uraiIsiSurat(String html) {
  final blok = <BlokIsiSurat>[];
  final pola = RegExp(
    r'<table[^>]*>(.*?)</table>|<p[^>]*>(.*?)</p>',
    caseSensitive: false,
    dotAll: true,
  );
  var cocok = false;
  for (final m in pola.allMatches(html)) {
    cocok = true;
    final tabel = m.group(1);
    if (tabel != null) {
      final baris = <({String label, String nilai})>[];
      for (final r in RegExp(
        r'<tr[^>]*>(.*?)</tr>',
        caseSensitive: false,
        dotAll: true,
      ).allMatches(tabel)) {
        final sel = RegExp(
          r'<t[hd][^>]*>(.*?)</t[hd]>',
          caseSensitive: false,
          dotAll: true,
        ).allMatches(r.group(1)!).map((s) => _teksPolos(s.group(1)!)).toList();
        if (sel.length >= 3) {
          baris.add((label: sel[0], nilai: sel.sublist(2).join(' ')));
        } else if (sel.length == 2) {
          baris.add((label: sel[0], nilai: sel[1]));
        }
      }
      if (baris.isNotEmpty) blok.add(BlokTabelIdentitas(baris));
    } else {
      final teks = _teksPolos(m.group(2) ?? '');
      if (teks.isNotEmpty) blok.add(BlokParagraf(teks));
    }
  }
  if (!cocok) {
    final teks = _teksPolos(html);
    if (teks.isNotEmpty) blok.add(BlokParagraf(teks));
  }
  return blok;
}

/// Lembar surat seperti kertas: kop, judul, nomor, isi,
/// tanda tangan. Dipakai pratinjau dan detail arsip.
/// Selalu terang seperti kertas, di tema apa pun.
class LembarSurat extends StatelessWidget {
  const LembarSurat({
    super.key,
    required this.kop,
    required this.jenisNama,
    required this.isiHtml,
    required this.penandatangan,
    this.nomorLengkap,
    this.tanggalLabel,
    this.dibatalkan = false,
    this.alasanBatal,
  });

  final KopSurat kop;
  final String? jenisNama;
  final String isiHtml;
  final PenandatanganSurat penandatangan;
  final String? nomorLengkap;
  final String? tanggalLabel;
  final bool dibatalkan;
  final String? alasanBatal;

  static const _tinta = Color(0xFF1A2433);
  static const _tintaRedup = Color(0xFF4A5A6E);

  @override
  Widget build(BuildContext context) {
    final blok = uraiIsiSurat(isiHtml);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD5E2EE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _kop(),
          const SizedBox(height: 10),
          const Divider(thickness: 2.4, color: _tinta, height: 2),
          const SizedBox(height: 2),
          const Divider(thickness: 0.8, color: _tinta, height: 2),
          const SizedBox(height: 20),
          Text(
            (jenisNama ?? 'Surat Keterangan').toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _tinta,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            nomorLengkap == null
                ? 'Nomor: — (belum diterbitkan)'
                : 'Nomor: $nomorLengkap',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _tintaRedup, fontSize: 13),
          ),
          if (dibatalkan) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEA),
                border: Border.all(color: const Color(0xFFC62828), width: 1.4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    'DIBATALKAN',
                    style: TextStyle(
                      color: Color(0xFFC62828),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  if (alasanBatal != null && alasanBatal!.isNotEmpty)
                    Text(
                      alasanBatal!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF8E2323),
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          for (final b in blok) ...[
            switch (b) {
              BlokParagraf(:final teks) => Text(
                teks,
                textAlign: TextAlign.justify,
                style: const TextStyle(
                  color: _tinta,
                  fontSize: 14.5,
                  height: 1.55,
                ),
              ),
              BlokTabelIdentitas(:final baris) => Column(
                children: [
                  for (final r in baris)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 132,
                            child: Text(
                              r.label,
                              style: const TextStyle(
                                color: _tinta,
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                          ),
                          const Text(
                            ':  ',
                            style: TextStyle(color: _tinta, fontSize: 14),
                          ),
                          Expanded(
                            child: Text(
                              r.nilai,
                              style: const TextStyle(
                                color: _tinta,
                                fontSize: 14,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            },
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 230,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tanggalLabel != null)
                    Text(
                      '${kop.namaDesa ?? 'Desa'}, $tanggalLabel',
                      style: const TextStyle(color: _tinta, fontSize: 14),
                    ),
                  const SizedBox(height: 4),
                  if (penandatangan.keterangan != null)
                    Text(
                      penandatangan.keterangan!,
                      style: const TextStyle(color: _tinta, fontSize: 14),
                    ),
                  Text(
                    penandatangan.jabatan ?? 'Kepala Desa',
                    style: const TextStyle(color: _tinta, fontSize: 14),
                  ),
                  const SizedBox(height: 56),
                  Text(
                    penandatangan.nama ?? '-',
                    style: const TextStyle(
                      color: _tinta,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kop() {
    final logo = kop.logoUrl;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (logo != null) ...[
          Image.network(
            logo,
            width: 56,
            height: 56,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(width: 56, height: 56),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            children: [
              if (kop.kabupaten != null)
                Text(
                  'PEMERINTAH KABUPATEN ${kop.kabupaten!.toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _tinta,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              if (kop.kecamatan != null)
                Text(
                  'KECAMATAN ${kop.kecamatan!.toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _tinta,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              Text(
                'DESA ${(kop.namaDesa ?? '').toUpperCase()}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _tinta,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              if (kop.barisKontak.isNotEmpty)
                Text(
                  kop.barisKontak,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _tintaRedup, fontSize: 11.5),
                ),
            ],
          ),
        ),
        if (logo != null) const SizedBox(width: 70),
      ],
    );
  }
}

/// Pilihan kertas cetak A4/F4 (pola panel), lalu unduh PDF.
Future<String?> dialogPilihKertas(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cetak surat (PDF)',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih ukuran kertas yang tersedia di kantor desa.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, 'A4'),
                    icon: const Icon(Icons.description_rounded),
                    label: const Text('Kertas A4'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context, 'F4'),
                    icon: const Icon(Icons.description_rounded),
                    label: const Text('Kertas F4'),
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
