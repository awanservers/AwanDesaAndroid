import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

/// Formulir tambah/ubah artikel: draf/terbit/terjadwal
/// (terbit + tanggal mendatang), sampul kamera/galeri,
/// kategori boleh kosong. Galat server tampil per kolom.
class LayarFormulirArtikel extends StatefulWidget {
  const LayarFormulirArtikel({
    super.key,
    required this.keadaan,
    this.awal,
    this.kategoriPilihan = const [],
  });

  final KeadaanApp keadaan;

  /// Detail artikel bila ubah; null bila tambah.
  final DetailArtikel? awal;

  /// Pilihan kategori saat tambah (detail membawa pilihannya).
  final List<({int id, String nama})> kategoriPilihan;

  @override
  State<LayarFormulirArtikel> createState() => _LayarFormulirArtikelState();
}

class _LayarFormulirArtikelState extends State<LayarFormulirArtikel> {
  final _kunciForm = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.awal?.judul ?? '');
  late final _ringkasan = TextEditingController(
    text: widget.awal?.ringkasan ?? '',
  );
  late final _isi = TextEditingController(text: widget.awal?.isi ?? '');

  int? _kategoriId;
  String _status = 'draf';
  DateTime? _diterbitkanPada;
  String? _sampulBaruPath;
  bool _hapusSampul = false;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;

  List<({int id, String nama})> get _pilihanKategori =>
      widget.awal?.kategoriPilihan.isNotEmpty == true
      ? widget.awal!.kategoriPilihan
      : widget.kategoriPilihan;

  @override
  void initState() {
    super.initState();
    _kategoriId = widget.awal?.kategoriArtikelId;
    _status = widget.awal?.status ?? 'draf';
    _diterbitkanPada = waktuFormulirKeDateTime(
      widget.awal?.diterbitkanPadaFormulir,
    );
  }

  @override
  void dispose() {
    _judul.dispose();
    _ringkasan.dispose();
    _isi.dispose();
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final kolom = <String, String>{
      'judul': _judul.text.trim(),
      'isi': _isi.text.trim(),
      'status': _status,
      if (_kategoriId != null) 'kategori_artikel_id': '$_kategoriId',
      if (_ringkasan.text.trim().isNotEmpty)
        'ringkasan': _ringkasan.text.trim(),
      // Terbit tanpa tanggal = terbit sekarang (server).
      if (_diterbitkanPada != null)
        'diterbitkan_pada': dateTimeKeFormulir(_diterbitkanPada!),
      if (_ubah && _hapusSampul) 'hapus_foto_sampul': '1',
    };
    try {
      final hasil = _ubah
          ? await widget.keadaan.api.ubahArtikel(
              widget.awal!.id,
              kolom,
              sampulPath: _sampulBaruPath,
            )
          : await widget.keadaan.api.tambahArtikel(
              kolom,
              sampulPath: _sampulBaruPath,
            );
      if (!mounted) return;
      tampilPesan(
        context,
        hasil.terjadwal
            ? 'Artikel dijadwalkan terbit; belum tampil di website publik.'
            : _ubah
            ? 'Artikel berhasil diperbarui.'
            : hasil.status == 'terbit'
            ? 'Artikel berhasil diterbitkan.'
            : 'Artikel disimpan sebagai draf.',
      );
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galatServer = e.errors ?? const {};
      });
      if (e.errors == null) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final terjadwal =
        _status == 'terbit' &&
        _diterbitkanPada != null &&
        _diterbitkanPada!.isAfter(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah artikel' : 'Tulis artikel')),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            PemilihFotoKonten(
              keadaan: widget.keadaan,
              fotoBaruPath: _sampulBaruPath,
              fotoLamaUrl: _hapusSampul ? null : widget.awal?.fotoSampulUrl,
              galat: _galat('foto_sampul'),
              onPilih: (path) => setState(() {
                _sampulBaruPath = path;
                _hapusSampul = false;
              }),
              onHapus: () => setState(() {
                _sampulBaruPath = null;
                _hapusSampul = true;
              }),
            ),
            const JudulKelompok('Isi artikel'),
            TextFormField(
              controller: _judul,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Judul artikel',
                errorText: _galat('judul'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Judul artikel wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int?>(
              initialValue: _pilihanKategori.any((k) => k.id == _kategoriId)
                  ? _kategoriId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Kategori',
                errorText: _galat('kategori_artikel_id'),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('— Tanpa kategori —'),
                ),
                for (final k in _pilihanKategori)
                  DropdownMenuItem<int?>(value: k.id, child: Text(k.nama)),
              ],
              onChanged: (v) => setState(() => _kategoriId = v),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _ringkasan,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Ringkasan (opsional)',
                hintText: 'Tampil di daftar artikel website desa.',
                errorText: _galat('ringkasan'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _isi,
              maxLines: 12,
              minLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Isi artikel',
                hintText:
                    'Tulis isi artikel. Pisahkan paragraf dengan baris '
                    'kosong; **teks** menjadi tebal.',
                alignLabelWithHint: true,
                errorText: _galat('isi'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Isi artikel wajib diisi.'
                  : null,
            ),
            const JudulKelompok('Penerbitan'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'draf',
                  icon: Icon(Icons.edit_note_rounded),
                  label: Text('Draf'),
                ),
                ButtonSegment(
                  value: 'terbit',
                  icon: Icon(Icons.publish_rounded),
                  label: Text('Terbit'),
                ),
              ],
              selected: {_status},
              onSelectionChanged: (s) => setState(() => _status = s.first),
            ),
            if (_galat('status') != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _galat('status')!,
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            const SizedBox(height: 14),
            KolomWaktuKonten(
              label: 'Tanggal terbit',
              nilai: _diterbitkanPada,
              bolehKosong: true,
              petunjukKosong: _status == 'terbit'
                  ? 'Kosong = terbit sekarang'
                  : 'Belum dipilih',
              galat: _galat('diterbitkan_pada'),
              onChanged: (v) => setState(() => _diterbitkanPada = v),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                terjadwal
                    ? 'Tanggal mendatang: artikel dijadwalkan dan belum '
                          'tampil di website publik sampai waktunya.'
                    : _status == 'draf'
                    ? 'Draf tidak tampil di website publik.'
                    : 'Artikel terbit tampil di website publik.',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _menyimpan
                    ? 'Menyimpan…'
                    : _status == 'draf'
                    ? 'Simpan draf'
                    : terjadwal
                    ? 'Jadwalkan terbit'
                    : 'Terbitkan artikel',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
