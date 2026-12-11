import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

/// Tab Galeri: grid foto website desa, tambah wajib foto,
/// ubah keterangan/urutan/foto, hapus sesuai izin.
class TabGaleri extends StatefulWidget {
  const TabGaleri({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabGaleri> createState() => _TabGaleriState();
}

class _TabGaleriState extends State<TabGaleri> {
  List<FotoGaleri> _items = const [];
  bool _memuat = true;
  String? _galat;

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('konten.tambah');
  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('konten.ubah');

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final hasil = await widget.keadaan.api.daftarGaleri();
      if (mounted) {
        setState(() {
          _items = hasil;
          _memuat = false;
        });
      }
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
        return;
      }
      if (mounted) {
        setState(() {
          _galat = e.pesan;
          _memuat = false;
        });
      }
    }
  }

  Future<void> _formulir([FotoGaleri? awal]) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LayarFormulirGaleri(keadaan: widget.keadaan, awal: awal),
      ),
    );
    if (berubah == true) await _muat();
  }

  void _pratinjau(FotoGaleri foto) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FotoPrivat(
              keadaan: widget.keadaan,
              fotoUrl: foto.fotoUrl,
              tinggi: 320,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                foto.keterangan ?? 'Tanpa keterangan',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat galeri…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : _items.isEmpty
          ? const KeadaanKosong(
              ikon: Icons.photo_library_outlined,
              judul: 'Belum ada foto galeri',
              keterangan:
                  'Foto kegiatan desa yang tampil di galeri website '
                  'desa akan muncul di sini.',
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
                itemCount: _items.length,
                itemBuilder: (context, i) {
                  final foto = _items[i];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          _bolehUbah ? _formulir(foto) : _pratinjau(foto),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: FotoPrivat(
                              keadaan: widget.keadaan,
                              fotoUrl: foto.fotoUrl,
                              tinggi: 140,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  foto.keterangan ?? 'Tanpa keterangan',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Urutan ${foto.urutan}',
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: tema.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () => _formulir(),
              icon: const Icon(Icons.add_a_photo_rounded),
              label: const Text('Foto'),
            )
          : null,
    );
  }
}

/// Formulir tambah/ubah foto galeri. Foto wajib saat tambah
/// dan tidak dapat dikosongkan saat ubah.
class LayarFormulirGaleri extends StatefulWidget {
  const LayarFormulirGaleri({super.key, required this.keadaan, this.awal});

  final KeadaanApp keadaan;
  final FotoGaleri? awal;

  @override
  State<LayarFormulirGaleri> createState() => _LayarFormulirGaleriState();
}

class _LayarFormulirGaleriState extends State<LayarFormulirGaleri> {
  final _kunciForm = GlobalKey<FormState>();
  late final _keterangan = TextEditingController(
    text: widget.awal?.keterangan ?? '',
  );
  late final _urutan = TextEditingController(
    text: widget.awal?.urutan.toString() ?? '',
  );
  String? _fotoBaruPath;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('konten.hapus');

  @override
  void dispose() {
    _keterangan.dispose();
    _urutan.dispose();
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    if (!_ubah && _fotoBaruPath == null) {
      setState(() {
        _galatServer = const {
          'foto': ['Foto galeri wajib dipilih.'],
        };
      });
      tampilPesan(context, 'Foto galeri wajib dipilih.');
      return;
    }
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final kolom = <String, String>{
      // Selalu kirim: kosong berarti keterangan dikosongkan di server.
      'keterangan': _keterangan.text.trim(),
      if (_urutan.text.trim().isNotEmpty) 'urutan': _urutan.text.trim(),
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahGaleri(
          widget.awal!.id,
          kolom,
          fotoPath: _fotoBaruPath,
        );
      } else {
        await widget.keadaan.api.tambahGaleri(kolom, fotoPath: _fotoBaruPath!);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Foto galeri diperbarui.' : 'Foto galeri ditambahkan.',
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

  Future<void> _hapus() async {
    final setuju = await dialogHapusKonten(
      context,
      judul: 'Hapus foto ini?',
      keterangan:
          'Foto galeri beserta berkasnya dihapus permanen dan '
          'tercatat di log aktivitas.',
    );
    if (!setuju || !mounted) return;
    try {
      await widget.keadaan.api.hapusGaleri(widget.awal!.id);
      if (!mounted) return;
      tampilPesan(context, 'Foto galeri berhasil dihapus.');
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_ubah ? 'Ubah foto galeri' : 'Tambah foto galeri'),
        actions: [
          if (_ubah && _bolehHapus)
            IconButton(
              tooltip: 'Hapus foto',
              onPressed: _hapus,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            PemilihFotoKonten(
              keadaan: widget.keadaan,
              fotoBaruPath: _fotoBaruPath,
              fotoLamaUrl: widget.awal?.fotoUrl,
              galat: _galat('foto'),
              onPilih: (path) => setState(() => _fotoBaruPath = path),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _keterangan,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Keterangan foto',
                hintText: 'Mis. Musyawarah dusun Krajan',
                errorText: _galat('keterangan'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _urutan,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Urutan tampil',
                hintText: _ubah ? null : 'Kosong = tampil terakhir',
                errorText: _galat('urutan'),
              ),
              validator: (v) {
                if (_ubah && (v == null || v.trim().isEmpty)) {
                  return 'Urutan tampil wajib diisi.';
                }
                if (v != null &&
                    v.trim().isNotEmpty &&
                    int.tryParse(v.trim()) == null) {
                  return 'Urutan tampil harus berupa angka.';
                }
                return null;
              },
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
              label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan foto'),
            ),
          ],
        ),
      ),
    );
  }
}
