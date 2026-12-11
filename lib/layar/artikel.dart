import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'artikel_formulir.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

Color warnaStatusArtikel(String statusLabel) => switch (statusLabel) {
  'Terbit' => const Color(0xFF2E7D5B),
  'Terjadwal' => const Color(0xFFE67E22),
  _ => const Color(0xFF5B7C99),
};

/// Tab Artikel: daftar + cari/filter status-kategori,
/// tambah/ubah/hapus sesuai izin konten.*.
class TabArtikel extends StatefulWidget {
  const TabArtikel({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabArtikel> createState() => _TabArtikelState();
}

class _TabArtikelState extends State<TabArtikel> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisArtikel> _items = const [];
  List<KategoriArtikel> _kategori = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  String? _galat;
  String? _status;
  int? _kategoriId;

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('konten.tambah');

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _kontrolCari.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final hasil = await widget.keadaan.api.daftarArtikel(
        q: _kontrolCari.text.trim(),
        status: _status,
        kategoriArtikelId: _kategoriId,
      );
      // Pilihan filter kategori; gagalnya tidak menjatuhkan daftar.
      var kategori = _kategori;
      try {
        kategori = await widget.keadaan.api.daftarKategoriArtikel();
      } on GalatApi {
        // Daftar artikel tetap tampil tanpa saringan kategori.
      }
      if (!mounted) return;
      setState(() {
        _items = hasil.items;
        _kategori = kategori;
        _halaman = hasil.halaman;
        _total = hasil.total;
        _adaLagi = hasil.adaLagi;
        _memuat = false;
      });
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

  Future<void> _muatLagi() async {
    if (_memuatLagi || !_adaLagi) return;
    setState(() => _memuatLagi = true);
    try {
      final hasil = await widget.keadaan.api.daftarArtikel(
        q: _kontrolCari.text.trim(),
        status: _status,
        kategoriArtikelId: _kategoriId,
        halaman: _halaman + 1,
      );
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...hasil.items];
        _halaman = hasil.halaman;
        _adaLagi = hasil.adaLagi;
        _memuatLagi = false;
      });
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() => _memuatLagi = false);
        await tanganiGalat(context, widget.keadaan, e);
      }
    }
  }

  void _cariBerubah(String _) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 450), _muat);
  }

  Future<void> _bukaFilterKategori() async {
    var dipilih = _kategoriId;
    final hasil = await showModalBottomSheet<int?>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saring kategori',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => dipilih = null),
                      child: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int?>(
                  initialValue: _kategori.any((k) => k.id == dipilih)
                      ? dipilih
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('— Semua kategori —'),
                    ),
                    for (final k in _kategori)
                      DropdownMenuItem<int?>(value: k.id, child: Text(k.nama)),
                  ],
                  onChanged: (v) => setState(() => dipilih = v),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, dipilih ?? -1),
                  child: const Text('Terapkan saringan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (hasil != null) {
      setState(() => _kategoriId = hasil < 0 ? null : hasil);
      await _muat();
    }
  }

  Future<void> _tambah() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirArtikel(
          keadaan: widget.keadaan,
          kategoriPilihan: [
            for (final k in _kategori) (id: k.id, nama: k.nama),
          ],
        ),
      ),
    );
    if (berubah == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _kontrolCari,
                    onChanged: _cariBerubah,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari judul artikel…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _kontrolCari.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _kontrolCari.clear();
                                _muat();
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Badge(
                  isLabelVisible: _kategoriId != null,
                  label: const Text('1'),
                  child: IconButton.filledTonal(
                    tooltip: 'Saring kategori',
                    onPressed: _bukaFilterKategori,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _status == null,
                  onSelected: (_) {
                    setState(() => _status = null);
                    _muat();
                  },
                ),
                for (final s in const [
                  ('terbit', 'Terbit'),
                  ('draf', 'Draf'),
                ]) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(s.$2),
                    selected: _status == s.$1,
                    onSelected: (_) {
                      setState(() => _status = s.$1);
                      _muat();
                    },
                  ),
                ],
              ],
            ),
          ),
          if (!_memuat && _galat == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$_total artikel',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          Expanded(child: _isi(tema)),
        ],
      ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: _tambah,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Artikel'),
            )
          : null,
    );
  }

  Widget _isi(ThemeData tema) {
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat artikel…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      final tersaring =
          _kontrolCari.text.trim().isNotEmpty ||
          _status != null ||
          _kategoriId != null;
      return KeadaanKosong(
        ikon: Icons.article_outlined,
        judul: 'Tidak ada artikel',
        keterangan: tersaring
            ? 'Tidak ada artikel yang cocok dengan pencarian/saringan ini.'
            : 'Belum ada artikel. Tulis artikel pertama untuk website desa.',
      );
    }
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        itemCount: _items.length + (_adaLagi ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i >= _items.length) {
            return OutlinedButton.icon(
              onPressed: _memuatLagi ? null : _muatLagi,
              icon: _memuatLagi
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded),
              label: Text(_memuatLagi ? 'Memuat…' : 'Muat lagi'),
            );
          }
          final a = _items[i];
          final warna = warnaStatusArtikel(a.statusLabel);
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LayarDetailArtikel(
                      keadaan: widget.keadaan,
                      artikelId: a.id,
                    ),
                  ),
                );
                if (berubah == true) await _muat();
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: FotoPrivat(
                      keadaan: widget.keadaan,
                      fotoUrl: a.fotoSampulUrl,
                      tinggi: 96,
                      ikon: Icons.article_outlined,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.judul,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              if (a.kategoriNama != null) a.kategoriNama!,
                              waktuKontenTampil(a.diterbitkanPadaTampil),
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Lencana(a.statusLabel, warna: warna),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Detail artikel: sampul, isi, ubah/hapus sesuai izin.
class LayarDetailArtikel extends StatefulWidget {
  const LayarDetailArtikel({
    super.key,
    required this.keadaan,
    required this.artikelId,
  });

  final KeadaanApp keadaan;
  final int artikelId;

  @override
  State<LayarDetailArtikel> createState() => _LayarDetailArtikelState();
}

class _LayarDetailArtikelState extends State<LayarDetailArtikel> {
  DetailArtikel? _detail;
  bool _memuat = true;
  String? _galat;
  bool _berubah = false;
  bool _bolehKembali = false;

  /// Pop satu kali dengan hasil: buka kunci PopScope dulu,
  /// baru pop, agar rute di bawahnya tidak ikut ter-pop.
  void _kembali(bool hasil) {
    if (_bolehKembali) return;
    setState(() => _bolehKembali = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, hasil);
    });
  }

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
      final d = await widget.keadaan.api.detailArtikel(widget.artikelId);
      if (mounted) {
        setState(() {
          _detail = d;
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

  Future<void> _ubah() async {
    final d = _detail;
    if (d == null) return;
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirArtikel(keadaan: widget.keadaan, awal: d),
      ),
    );
    if (berubah == true) {
      _berubah = true;
      await _muat();
    }
  }

  Future<void> _hapus() async {
    final d = _detail;
    if (d == null) return;
    final setuju = await dialogHapusKonten(
      context,
      judul: 'Hapus artikel ini?',
      keterangan:
          'Artikel "${d.judul}" beserta foto sampulnya dihapus '
          'permanen dan tercatat di log aktivitas.',
    );
    if (!setuju || !mounted) return;
    try {
      await widget.keadaan.api.hapusArtikel(widget.artikelId);
      if (!mounted) return;
      tampilPesan(context, 'Artikel berhasil dihapus.');
      _kembali(true);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final d = _detail;
    return PopScope(
      canPop: _bolehKembali,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali(_berubah);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail artikel'),
          actions: [
            if (_bolehUbah && d != null)
              IconButton(
                tooltip: 'Ubah artikel',
                onPressed: _ubah,
                icon: const Icon(Icons.edit_rounded),
              ),
            if (_bolehHapus && d != null)
              IconButton(
                tooltip: 'Hapus artikel',
                onPressed: _hapus,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: _memuat
            ? const KeadaanMemuat(pesan: 'Memuat artikel…')
            : _galat != null
            ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
            : RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    if (d!.fotoSampulUrl != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FotoPrivat(
                          keadaan: widget.keadaan,
                          fotoUrl: d.fotoSampulUrl,
                          tinggi: 220,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Text(
                      d.judul,
                      style: tema.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Lencana(
                          d.statusLabel,
                          warna: warnaStatusArtikel(d.statusLabel),
                        ),
                        if (d.kategoriNama != null ||
                            d.kategoriArtikelId != null)
                          Lencana(
                            d.kategoriNama ??
                                d.kategoriPilihan
                                    .where((k) => k.id == d.kategoriArtikelId)
                                    .firstOrNull
                                    ?.nama ??
                                'Tanpa kategori',
                            warna: const Color(0xFF6C5CE7),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      d.status == 'draf'
                          ? 'Draf, belum tampil di website publik.'
                          : d.terjadwal
                          ? 'Dijadwalkan terbit '
                                '${waktuKontenTampil(d.diterbitkanPadaLabel)}; '
                                'belum tampil di website publik.'
                          : 'Terbit '
                                '${waktuKontenTampil(d.diterbitkanPadaLabel)} '
                                'di website publik.',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (d.ringkasan != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        d.ringkasan!,
                        style: tema.textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    TeksIsiKonten(d.isi),
                  ],
                ),
              ),
      ),
    );
  }
}
