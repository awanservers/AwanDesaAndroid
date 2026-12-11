import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../api_layanan.dart';
import '../keadaan.dart';
import '../model_layanan.dart';
import 'bersama.dart';

/// Formulir tambah/ubah aset: satuan jumlah terkunci 1,
/// kategori terkunci satuan tidak bisa massal, foto
/// kamera/galeri. Galat server tampil per kolom, termasuk
/// 409 massal menjadi satuan di kolom pencatatan.
class LayarFormulirAset extends StatefulWidget {
  const LayarFormulirAset({super.key, required this.keadaan, this.awal});

  final KeadaanApp keadaan;

  /// Detail aset bila ubah; null bila tambah.
  final DetailAset? awal;

  @override
  State<LayarFormulirAset> createState() => _LayarFormulirAsetState();
}

class _LayarFormulirAsetState extends State<LayarFormulirAset> {
  final _kunciForm = GlobalKey<FormState>();
  late final _kode = TextEditingController(text: widget.awal?.kode ?? '');
  late final _nama = TextEditingController(text: widget.awal?.nama ?? '');
  late final _jumlah = TextEditingController(
    text: '${widget.awal?.jumlah ?? 1}',
  );
  late final _satuan = TextEditingController(
    text: widget.awal?.satuan ?? 'unit',
  );
  late final _lokasi = TextEditingController(text: widget.awal?.lokasi ?? '');
  late final _penanggung = TextEditingController(
    text: widget.awal?.penanggungJawab ?? '',
  );
  late final _tahun = TextEditingController(
    text: widget.awal?.tahunPerolehan?.toString() ?? '',
  );
  late final _sumber = TextEditingController(
    text: widget.awal?.sumberPerolehan ?? '',
  );
  late final _nilai = TextEditingController(
    text: widget.awal?.nilaiPerolehan?.toString() ?? '',
  );
  late final _keterangan = TextEditingController(
    text: widget.awal?.keterangan ?? '',
  );

  String? _kategori;
  String _pencatatan = 'satuan';
  String _kondisi = 'baik';
  String? _fotoBaruPath;
  bool _hapusFoto = false;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;
  bool get _satuanTerkunci => asetSatuan(_kategori, _pencatatan);
  bool get _kategoriTerkunci => kategoriTerkunciSatuan.contains(_kategori);

  List<PilihanTeks> get _kategoriPilihan =>
      widget.awal?.kategoriPilihan.isNotEmpty == true
      ? widget.awal!.kategoriPilihan
      : kategoriAset;
  List<PilihanTeks> get _kondisiPilihan =>
      widget.awal?.kondisiPilihan.isNotEmpty == true
      ? widget.awal!.kondisiPilihan
      : kondisiAset;

  @override
  void initState() {
    super.initState();
    _kategori = widget.awal?.kategori;
    _pencatatan = widget.awal?.pencatatan ?? 'satuan';
    _kondisi = widget.awal?.kondisi ?? 'baik';
    if (_satuanTerkunci) _jumlah.text = '1';
  }

  @override
  void dispose() {
    for (final k in [
      _kode,
      _nama,
      _jumlah,
      _satuan,
      _lokasi,
      _penanggung,
      _tahun,
      _sumber,
      _nilai,
      _keterangan,
    ]) {
      k.dispose();
    }
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  void _kategoriBerubah(String? nilai) {
    setState(() {
      _kategori = nilai;
      if (_kategoriTerkunci) _pencatatan = 'satuan';
      if (_satuanTerkunci) _jumlah.text = '1';
    });
  }

  void _pencatatanBerubah(String? nilai) {
    if (nilai == null) return;
    setState(() {
      _pencatatan = nilai;
      if (_satuanTerkunci) _jumlah.text = '1';
    });
  }

  Future<void> _pilihFoto(ImageSource sumber) async {
    final berkas = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (berkas != null && mounted) {
      setState(() {
        _fotoBaruPath = berkas.path;
        _hapusFoto = false;
      });
    }
  }

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    if (_kategori == null) {
      tampilPesan(context, 'Kategori aset wajib dipilih.');
      return;
    }
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final kolom = <String, String>{
      'kode': _kode.text.trim().toUpperCase(),
      'nama': _nama.text.trim(),
      'kategori': _kategori!,
      'pencatatan': _pencatatan,
      'jumlah': _satuanTerkunci ? '1' : _jumlah.text.trim(),
      'satuan': _satuan.text.trim(),
      'kondisi': _kondisi,
      'lokasi': _lokasi.text.trim(),
      'penanggung_jawab': _penanggung.text.trim(),
      'tahun_perolehan': _tahun.text.trim(),
      'sumber_perolehan': _sumber.text.trim(),
      'nilai_perolehan': _nilai.text.trim().isEmpty ? '0' : _nilai.text.trim(),
      'keterangan': _keterangan.text.trim(),
      if (_ubah && _hapusFoto) 'hapus_foto': '1',
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahAset(
          widget.awal!.id,
          kolom,
          fotoPath: _fotoBaruPath,
        );
      } else {
        await widget.keadaan.api.tambahAset(kolom, fotoPath: _fotoBaruPath);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Data aset diperbarui.' : 'Aset ditambahkan.',
      );
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galatServer = e.errors ?? const {};
      });
      // 409 massal→satuan membawa galat kolom pencatatan;
      // pesan utuhnya juga ditampilkan agar alasannya jelas.
      if (e.errors == null || e.status == 409) {
        await tanganiGalat(context, widget.keadaan, e);
      }
    }
  }

  Widget _kolomTeks(
    TextEditingController kontrol,
    String label, {
    String? kolom,
    String? petunjuk,
    TextInputType? papan,
    int baris = 1,
    bool wajib = false,
    bool aktif = true,
    TextCapitalization kapital = TextCapitalization.none,
  }) => TextFormField(
    controller: kontrol,
    enabled: aktif,
    maxLines: baris,
    keyboardType: papan,
    textCapitalization: kapital,
    decoration: InputDecoration(
      labelText: label,
      hintText: petunjuk,
      errorText: kolom == null ? null : _galat(kolom),
    ),
    validator: wajib
        ? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi.' : null
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final adaFotoLama =
        _ubah && widget.awal!.adaFoto && !_hapusFoto && _fotoBaruPath == null;
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah aset' : 'Tambah aset')),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            if (_fotoBaruPath != null || adaFotoLama) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _fotoBaruPath != null
                    ? Image.file(
                        File(_fotoBaruPath!),
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : FotoPrivat(
                        keadaan: widget.keadaan,
                        fotoUrl: widget.awal!.fotoUrl,
                        tinggi: 200,
                      ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pilihFoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pilihFoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Galeri'),
                  ),
                ),
                if (adaFotoLama || _fotoBaruPath != null) ...[
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    tooltip: 'Hapus foto',
                    onPressed: () => setState(() {
                      _fotoBaruPath = null;
                      _hapusFoto = true;
                    }),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ],
            ),
            const JudulKelompok('Data aset'),
            _kolomTeks(
              _kode,
              'Kode inventaris',
              kolom: 'kode',
              petunjuk: 'Mis. INV-001',
              wajib: true,
              kapital: TextCapitalization.characters,
            ),
            const SizedBox(height: 14),
            _kolomTeks(_nama, 'Nama aset', kolom: 'nama', wajib: true),
            const SizedBox(height: 14),
            PilihanTeksDropdown(
              label: 'Kategori',
              nilai: _kategori,
              pilihan: _kategoriPilihan,
              galat: _galat('kategori'),
              onChanged: _kategoriBerubah,
            ),
            const SizedBox(height: 14),
            PilihanTeksDropdown(
              label: 'Pencatatan',
              nilai: _pencatatan,
              pilihan: const [
                PilihanTeks('satuan', 'Satuan (satu data satu barang)'),
                PilihanTeks('massal', 'Massal (barang semerk sejenis)'),
              ],
              galat: _galat('pencatatan'),
              onChanged: _kategoriTerkunci ? (_) {} : _pencatatanBerubah,
            ),
            if (_kategoriTerkunci)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Kategori ini selalu dicatat satuan.',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _kolomTeks(
                    _jumlah,
                    'Jumlah',
                    kolom: 'jumlah',
                    wajib: true,
                    aktif: !_satuanTerkunci,
                    papan: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _kolomTeks(
                    _satuan,
                    'Satuan',
                    kolom: 'satuan',
                    petunjuk: 'unit, buah, bidang…',
                    wajib: true,
                  ),
                ),
              ],
            ),
            if (_satuanTerkunci)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Pencatatan satuan: jumlah terkunci 1, tiap barang '
                  'punya kode inventaris sendiri.',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            PilihanTeksDropdown(
              label: 'Kondisi',
              nilai: _kondisi,
              pilihan: _kondisiPilihan,
              galat: _galat('kondisi'),
              onChanged: (v) => setState(() => _kondisi = v ?? 'baik'),
            ),
            const JudulKelompok('Penempatan dan perolehan'),
            _kolomTeks(_lokasi, 'Lokasi', kolom: 'lokasi'),
            const SizedBox(height: 14),
            _kolomTeks(
              _penanggung,
              'Penanggung jawab',
              kolom: 'penanggung_jawab',
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _kolomTeks(
                    _tahun,
                    'Tahun perolehan',
                    kolom: 'tahun_perolehan',
                    papan: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _kolomTeks(
                    _sumber,
                    'Sumber perolehan',
                    kolom: 'sumber_perolehan',
                    petunjuk: 'APBDes, hibah…',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _kolomTeks(
              _nilai,
              _pencatatan == 'massal'
                  ? 'Nilai perolehan per unit (Rp)'
                  : 'Nilai perolehan (Rp)',
              kolom: 'nilai_perolehan',
              papan: TextInputType.number,
            ),
            const SizedBox(height: 14),
            _kolomTeks(
              _keterangan,
              'Keterangan',
              kolom: 'keterangan',
              baris: 3,
            ),
            if (_galat('foto') != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _galat('foto')!,
                  style: TextStyle(color: tema.colorScheme.error),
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
              label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan aset'),
            ),
          ],
        ),
      ),
    );
  }
}
