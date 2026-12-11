import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_kependudukan.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import 'bersama.dart';
import 'penduduk_detail.dart';
import 'penduduk_formulir.dart';

/// Daftar penduduk: cari (nama/NIK lengkap via POST, hasil
/// tersamar), filter panel, paginasi muat lagi, cetak/ekspor.
class LayarPenduduk extends StatefulWidget {
  const LayarPenduduk({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarPenduduk> createState() => _LayarPendudukState();
}

class _LayarPendudukState extends State<LayarPenduduk> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisPenduduk> _items = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  bool _sibukBerkas = false;
  String? _galat;

  Map<String, String?> _filter = const {};
  List<WilayahDusun> _pohon = const [];
  List<Pilihan> _statusDomisili = const [];

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('penduduk.tambah');
  bool get _bolehEkspor => widget.keadaan.sesi!.punyaIzin('penduduk.ekspor');
  int get _jumlahFilter =>
      _filter.values.where((v) => v != null && v.isNotEmpty).length;

  @override
  void initState() {
    super.initState();
    _muat();
    _muatPilihan();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _kontrolCari.dispose();
    super.dispose();
  }

  Future<void> _muatPilihan() async {
    try {
      final pohon = await widget.keadaan.api.wilayah();
      final kategori = await widget.keadaan.api.pilihanKategori();
      if (!mounted) return;
      setState(() {
        _pohon = pohon;
        _statusDomisili = kategori['status_domisili'] ?? const [];
      });
    } catch (_) {
      // Filter tetap bisa dipakai sebagian; daftar utama jalan.
    }
  }

  Future<Halaman<BarisPenduduk>> _ambil(int halaman) {
    final q = _kontrolCari.text.trim();
    if (q.isEmpty) {
      return widget.keadaan.api.daftarPenduduk(
        filter: _filter,
        halaman: halaman,
      );
    }
    return widget.keadaan.api.cariPenduduk(
      q,
      filter: _filter,
      halaman: halaman,
    );
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final hasil = await _ambil(1);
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
      final hasil = await _ambil(_halaman + 1);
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
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saring penduduk',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => filter = const {}),
                      child: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PilihanDropdown(
                  label: 'Status aktif',
                  wajib: false,
                  nilai: switch (filter['status_aktif']) {
                    'aktif' => 1,
                    'meninggal' => 2,
                    'pindah' => 3,
                    _ => null,
                  },
                  pilihan: const [
                    Pilihan(1, 'Aktif'),
                    Pilihan(2, 'Meninggal dunia'),
                    Pilihan(3, 'Pindah keluar'),
                  ],
                  onChanged: (id) => setState(
                    () => filter = {
                      ...filter,
                      'status_aktif': switch (id) {
                        1 => 'aktif',
                        2 => 'meninggal',
                        3 => 'pindah',
                        _ => null,
                      },
                    },
                  ),
                ),
                const SizedBox(height: 14),
                PilihanDropdown(
                  label: 'Status domisili',
                  wajib: false,
                  nilai: int.tryParse(filter['status_domisili_id'] ?? ''),
                  pilihan: _statusDomisili,
                  onChanged: (id) => setState(
                    () => filter = {
                      ...filter,
                      'status_domisili_id': id?.toString(),
                    },
                  ),
                ),
                const SizedBox(height: 14),
                PemilihWilayah(
                  pohon: _pohon,
                  bolehKosong: true,
                  dusunId: int.tryParse(filter['dusun_id'] ?? ''),
                  rwId: int.tryParse(filter['rw_id'] ?? ''),
                  rtId: int.tryParse(filter['rt_id'] ?? ''),
                  onChanged: (d, r, t) => setState(
                    () => filter = {
                      ...filter,
                      'dusun_id': d?.toString(),
                      'rw_id': r?.toString(),
                      'rt_id': t?.toString(),
                    },
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, filter),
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

  Future<void> _berkas(bool ekspor) async {
    setState(() => _sibukBerkas = true);
    try {
      final berkas = ekspor
          ? await denganKonfirmasiSandi(
              context,
              widget.keadaan,
              () => widget.keadaan.api.eksporPenduduk(_filter),
            )
          : await widget.keadaan.api.cetakPenduduk(_filter);
      if (berkas != null && mounted) {
        await tawarkanBerkas(context, berkas);
      }
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibukBerkas = false);
    }
  }

  Future<void> _tambah() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirPenduduk(keadaan: widget.keadaan),
      ),
    );
    if (berubah == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Penduduk'),
        actions: [
          IconButton(
            tooltip: 'Cetak daftar (PDF)',
            onPressed: _sibukBerkas ? null : () => _berkas(false),
            icon: const Icon(Icons.print_rounded),
          ),
          if (_bolehEkspor)
            IconButton(
              tooltip: 'Ekspor CSV',
              onPressed: _sibukBerkas ? null : () => _berkas(true),
              icon: const Icon(Icons.download_rounded),
            ),
        ],
      ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: _tambah,
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Tambah'),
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
                      hintText: 'Cari nama atau NIK lengkap…',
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
          if (!_memuat && _galat == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$_total penduduk',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          Expanded(child: _isi(tema)),
        ],
      ),
    );
  }

  Widget _isi(ThemeData tema) {
    if (_memuat) return const KeadaanMemuat();
    if (_galat != null) {
      return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    }
    if (_items.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.people_outline_rounded,
        judul: 'Tidak ada penduduk',
        keterangan: _kontrolCari.text.trim().isEmpty && _jumlahFilter == 0
            ? 'Belum ada data penduduk. Tambahkan lewat tombol Tambah.'
            : 'Tidak ada yang cocok dengan pencarian/saringan ini. '
                  'NIK hanya ketemu bila ditulis lengkap 16 digit.',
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
          final p = _items[i];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: tema.colorScheme.primary.withValues(
                  alpha: 0.12,
                ),
                child: Text(
                  p.inisial,
                  style: TextStyle(
                    color: tema.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              title: Text(
                p.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  'NIK ${p.nikMasked ?? '-'}',
                  if (p.hubunganKeluarga != null) p.hubunganKeluarga!,
                  if (p.wilayah.isNotEmpty) p.wilayah,
                  if (p.statusAktif != 'aktif') statusAktifLabel(p.statusAktif),
                ].join(' · '),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: tema.colorScheme.outline,
              ),
              onTap: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LayarDetailPenduduk(
                      keadaan: widget.keadaan,
                      pendudukId: p.id,
                    ),
                  ),
                );
                if (berubah == true) await _muat();
              },
            ),
          );
        },
      ),
    );
  }
}
