import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../api_layanan.dart';
import '../keadaan.dart';
import '../model_layanan.dart';
import 'bersama.dart';
import 'inventaris_detail.dart';
import 'inventaris_formulir.dart';

/// Daftar Inventaris: filter kategori/kondisi/lokasi/status/cari,
/// ringkasan jumlah (tanpa rupiah), scan label QR, ekspor/cetak/
/// label PDF filter. Tombol sesuai izin inventaris.*.
class LayarInventaris extends StatefulWidget {
  const LayarInventaris({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarInventaris> createState() => _LayarInventarisState();
}

class _LayarInventarisState extends State<LayarInventaris> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisAset> _items = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  String? _sibukAksi;
  String? _galat;

  Map<String, String?> _filter = const {'status': 'aktif'};

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('inventaris.tambah');
  bool get _bolehEkspor => widget.keadaan.sesi!.punyaIzin('inventaris.ekspor');
  int get _jumlahFilter => _filter.entries
      .where(
        (e) =>
            e.value != null &&
            e.value!.isNotEmpty &&
            !(e.key == 'status' && e.value == 'aktif'),
      )
      .length;

  Map<String, String?> get _filterKirim => {
    ..._filter,
    'q': _kontrolCari.text.trim(),
  };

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
      final hasil = await widget.keadaan.api.daftarInventaris(
        filter: _filterKirim,
      );
      if (!mounted) return;
      setState(() {
        _items = hasil.items;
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
      final hasil = await widget.keadaan.api.daftarInventaris(
        filter: _filterKirim,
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

  Future<void> _bukaFilter() async {
    var filter = Map<String, String?>.of(_filter);
    final kontrolLokasi = TextEditingController(text: filter['lokasi'] ?? '');
    final hasil = await showModalBottomSheet<Map<String, String?>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saring inventaris',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        filter = const {'status': 'aktif'};
                        kontrolLokasi.clear();
                      }),
                      child: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PilihanTeksDropdown(
                  label: 'Status',
                  nilai: filter['status'] ?? 'aktif',
                  pilihan: statusFilterAset,
                  onChanged: (v) =>
                      setState(() => filter = {...filter, 'status': v}),
                ),
                const SizedBox(height: 14),
                PilihanTeksDropdown(
                  label: 'Kategori',
                  wajib: false,
                  nilai: filter['kategori'],
                  pilihan: kategoriAset,
                  onChanged: (v) =>
                      setState(() => filter = {...filter, 'kategori': v}),
                ),
                const SizedBox(height: 14),
                PilihanTeksDropdown(
                  label: 'Kondisi',
                  wajib: false,
                  nilai: filter['kondisi'],
                  pilihan: kondisiAset,
                  onChanged: (v) =>
                      setState(() => filter = {...filter, 'kondisi': v}),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: kontrolLokasi,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi (persis)',
                    hintText: 'Mis. Balai Desa',
                  ),
                ),
                const SizedBox(height: 14),
                PilihanTeksDropdown(
                  label: 'Urutkan',
                  nilai: filter['urut'] ?? 'terbaru',
                  pilihan: const [
                    PilihanTeks('terbaru', 'Terbaru'),
                    PilihanTeks('kode', 'Kode'),
                    PilihanTeks('nama', 'Nama'),
                  ],
                  onChanged: (v) =>
                      setState(() => filter = {...filter, 'urut': v}),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, {
                    ...filter,
                    'lokasi': kontrolLokasi.text.trim().isEmpty
                        ? null
                        : kontrolLokasi.text.trim(),
                  }),
                  child: const Text('Terapkan saringan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (hasil != null) {
      setState(() => _filter = hasil);
      await _muat();
    }
  }

  Future<void> _aksiBerkas(
    String nama,
    Future<dynamic> Function() unduh,
  ) async {
    setState(() => _sibukAksi = nama);
    try {
      final berkas = await unduh();
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibukAksi = null);
    }
  }

  Future<void> _bukaDetail(int id) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarDetailAset(keadaan: widget.keadaan, asetId: id),
      ),
    );
    if (berubah == true) await _muat();
  }

  /// Scan QR label / ketik kode manual → detail aset.
  /// Kode tak dikenal: pesan jelas dari server, tetap di sini.
  Future<void> _pindai() async {
    final kode = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const LayarPindaiLabel()));
    if (kode == null || kode.trim().isEmpty || !mounted) return;
    await _bukaKode(kode);
  }

  Future<void> _ketikKode() async {
    final kontrol = TextEditingController();
    final kode = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.qr_code_2_rounded),
        title: const Text('Ketik kode aset'),
        content: TextField(
          controller: kontrol,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Kode inventaris',
            hintText: 'Mis. INV-001',
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, kontrol.text),
            child: const Text('Cari aset'),
          ),
        ],
      ),
    );
    if (kode == null || kode.trim().isEmpty || !mounted) return;
    await _bukaKode(kode);
  }

  Future<void> _bukaKode(String kode) async {
    setState(() => _sibukAksi = 'kode');
    try {
      final aset = await widget.keadaan.api.asetDariKode(kode);
      if (!mounted) return;
      setState(() => _sibukAksi = null);
      await _bukaDetail(aset.id);
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() => _sibukAksi = null);
        await tanganiGalat(context, widget.keadaan, e);
      }
    }
  }

  Future<void> _tambah() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirAset(keadaan: widget.keadaan),
      ),
    );
    if (berubah == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final api = widget.keadaan.api;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris'),
        actions: [
          IconButton(
            tooltip: 'Pindai label QR',
            onPressed: _sibukAksi == null ? _pindai : null,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          IconButton(
            tooltip: 'Ketik kode aset',
            onPressed: _sibukAksi == null ? _ketikKode : null,
            icon: const Icon(Icons.keyboard_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Cetak dan ekspor',
            enabled: _sibukAksi == null,
            onSelected: (aksi) => switch (aksi) {
              'label' => _aksiBerkas(
                'label',
                () => api.labelInventaris(_filterKirim),
              ),
              'cetak' => _aksiBerkas(
                'cetak',
                () => api.cetakInventaris(_filterKirim),
              ),
              _ => _aksiBerkas(
                'ekspor',
                () => api.eksporInventaris(_filterKirim),
              ),
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'label',
                child: ListTile(
                  leading: Icon(Icons.qr_code_2_rounded),
                  title: Text('Cetak label QR (PDF)'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'cetak',
                child: ListTile(
                  leading: Icon(Icons.print_rounded),
                  title: Text('Cetak laporan (PDF)'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              if (_bolehEkspor)
                const PopupMenuItem(
                  value: 'ekspor',
                  child: ListTile(
                    leading: Icon(Icons.download_rounded),
                    title: Text('Ekspor (CSV)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: _tambah,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah aset'),
            )
          : null,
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
                      hintText: 'Cari kode atau nama aset…',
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
                  isLabelVisible: _jumlahFilter > 0,
                  label: Text('$_jumlahFilter'),
                  child: IconButton.filledTonal(
                    tooltip: 'Saring',
                    onPressed: _bukaFilter,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          if (!_memuat && _galat == null) _ringkasan(tema),
          Expanded(child: _isi(tema)),
        ],
      ),
    );
  }

  /// Ringkasan jumlah saja, tanpa nominal rupiah.
  Widget _ringkasan(ThemeData tema) {
    final unitTampil = _items.fold(0, (j, a) => j + a.jumlah);
    final dipinjam = _items.where((a) => a.dipinjam).length;
    final terlambat = _items.where((a) => a.pinjamTerlambat).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          [
            '$_total aset',
            if (_items.isNotEmpty) '$unitTampil unit tampil',
            if (dipinjam > 0) '$dipinjam dipinjam',
            if (terlambat > 0) '$terlambat terlambat kembali',
          ].join(' · '),
          style: tema.textTheme.bodySmall?.copyWith(
            color: terlambat > 0
                ? tema.colorScheme.error
                : tema.colorScheme.onSurfaceVariant,
            fontWeight: terlambat > 0 ? FontWeight.w700 : null,
          ),
        ),
      ),
    );
  }

  Widget _isi(ThemeData tema) {
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat inventaris…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      final tersaring =
          _kontrolCari.text.trim().isNotEmpty || _jumlahFilter > 0;
      return KeadaanKosong(
        ikon: Icons.inventory_2_outlined,
        judul: 'Tidak ada aset',
        keterangan: tersaring
            ? 'Tidak ada aset yang cocok dengan pencarian/saringan ini.'
            : 'Belum ada aset tercatat. Tambah aset pertama lewat tombol '
                  'Tambah aset.',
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
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: a.adaFoto
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: FotoPrivat(
                          keadaan: widget.keadaan,
                          fotoUrl: a.fotoUrl,
                          tinggi: 48,
                          ikon: Icons.inventory_2_rounded,
                        ),
                      ),
                    )
                  : Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D5B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.inventory_2_rounded,
                        color: Color(0xFF2E7D5B),
                      ),
                    ),
              title: Text(
                a.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  a.kode,
                  '${a.jumlah} ${a.satuan ?? 'unit'}',
                  if (a.kategoriLabel != null) a.kategoriLabel!,
                  if (a.lokasi != null) a.lokasi!,
                  if (a.kondisiLabel != null) a.kondisiLabel!,
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: a.dihapuskan
                  ? Lencana('Dihapuskan', warna: tema.colorScheme.outline)
                  : a.pinjamTerlambat
                  ? Lencana('Terlambat', warna: tema.colorScheme.error)
                  : a.dipinjam
                  ? const Lencana('Dipinjam', warna: Color(0xFFE67E22))
                  : null,
              onTap: () => _bukaDetail(a.id),
            ),
          );
        },
      ),
    );
  }
}

/// Pindai QR label aset; hasil mentah (kode/id/URL label lama)
/// diserahkan ke server lewat GET /inventaris/kode/{kode}.
class LayarPindaiLabel extends StatefulWidget {
  const LayarPindaiLabel({super.key});

  @override
  State<LayarPindaiLabel> createState() => _LayarPindaiLabelState();
}

class _LayarPindaiLabelState extends State<LayarPindaiLabel> {
  bool _sudah = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai label aset')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (tangkapan) {
              if (_sudah) return;
              final nilai = tangkapan.barcodes.firstOrNull?.rawValue;
              if (nilai != null && nilai.isNotEmpty) {
                _sudah = true;
                Navigator.of(context).pop(nilai);
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Arahkan kamera ke label QR yang ditempel di barang.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
