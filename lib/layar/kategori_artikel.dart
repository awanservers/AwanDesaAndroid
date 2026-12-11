import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

/// Tab Kategori artikel: daftar + jumlah artikel, CRUD
/// sesuai izin. Kategori dihapus membuat artikelnya tanpa
/// kategori, tidak ikut terhapus.
class TabKategoriArtikel extends StatefulWidget {
  const TabKategoriArtikel({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabKategoriArtikel> createState() => _TabKategoriArtikelState();
}

class _TabKategoriArtikelState extends State<TabKategoriArtikel> {
  List<KategoriArtikel> _items = const [];
  bool _memuat = true;
  String? _galat;

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('konten.tambah');
  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('konten.ubah');
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('konten.hapus');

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
      final hasil = await widget.keadaan.api.daftarKategoriArtikel();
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

  Future<void> _formulir([KategoriArtikel? awal]) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LayarFormulirKategori(keadaan: widget.keadaan, awal: awal),
      ),
    );
    if (berubah == true) await _muat();
  }

  Future<void> _hapus(KategoriArtikel k) async {
    final setuju = await dialogHapusKonten(
      context,
      judul: 'Hapus kategori ini?',
      keterangan:
          'Kategori "${k.nama}" dihapus. ${k.jumlahArtikel} artikel di '
          'kategori ini menjadi tanpa kategori, tidak ikut terhapus.',
    );
    if (!setuju || !mounted) return;
    try {
      await widget.keadaan.api.hapusKategoriArtikel(k.id);
      if (!mounted) return;
      tampilPesan(context, 'Kategori berhasil dihapus.');
      await _muat();
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat kategori…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : _items.isEmpty
          ? const KeadaanKosong(
              ikon: Icons.label_outline_rounded,
              judul: 'Belum ada kategori',
              keterangan:
                  'Kategori mengelompokkan artikel di website desa, '
                  'mis. Pemerintahan, Pembangunan, Kemasyarakatan.',
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final k = _items[i];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C5CE7)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.label_rounded,
                          color: Color(0xFF6C5CE7),
                        ),
                      ),
                      title: Text(
                        k.nama,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${k.jumlahArtikel} artikel · urutan ${k.urutan}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_bolehHapus)
                            IconButton(
                              tooltip: 'Hapus kategori',
                              onPressed: () => _hapus(k),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: tema.colorScheme.error,
                              ),
                            ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tema.colorScheme.outline,
                          ),
                        ],
                      ),
                      onTap: _bolehUbah ? () => _formulir(k) : null,
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () => _formulir(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Kategori'),
            )
          : null,
    );
  }
}

/// Formulir tambah/ubah kategori artikel.
class LayarFormulirKategori extends StatefulWidget {
  const LayarFormulirKategori({super.key, required this.keadaan, this.awal});

  final KeadaanApp keadaan;
  final KategoriArtikel? awal;

  @override
  State<LayarFormulirKategori> createState() => _LayarFormulirKategoriState();
}

class _LayarFormulirKategoriState extends State<LayarFormulirKategori> {
  final _kunciForm = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.awal?.nama ?? '');
  late final _urutan = TextEditingController(
    text: widget.awal?.urutan.toString() ?? '',
  );
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;

  @override
  void dispose() {
    _nama.dispose();
    _urutan.dispose();
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final body = <String, dynamic>{
      'nama': _nama.text.trim(),
      // Urutan kosong saat tambah = tampil terakhir (server);
      // saat ubah wajib diisi.
      if (_urutan.text.trim().isNotEmpty)
        'urutan': int.tryParse(_urutan.text.trim()) ?? _urutan.text.trim(),
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahKategoriArtikel(widget.awal!.id, body);
      } else {
        await widget.keadaan.api.tambahKategoriArtikel(body);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Kategori berhasil diperbarui.' : 'Kategori ditambahkan.',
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
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah kategori' : 'Tambah kategori')),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            TextFormField(
              controller: _nama,
              autofocus: !_ubah,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nama kategori',
                hintText: 'Mis. Pembangunan',
                errorText: _galat('nama'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama kategori wajib diisi.'
                  : null,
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
                  return 'Urutan wajib diisi.';
                }
                if (v != null &&
                    v.trim().isNotEmpty &&
                    int.tryParse(v.trim()) == null) {
                  return 'Urutan harus berupa angka.';
                }
                return null;
              },
            ),
            if (_ubah) ...[
              const SizedBox(height: 14),
              Text(
                '${widget.awal!.jumlahArtikel} artikel memakai kategori ini. '
                'Alamat kategori di website tidak berubah walau nama diganti.',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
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
              label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan kategori'),
            ),
          ],
        ),
      ),
    );
  }
}
