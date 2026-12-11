import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_surat.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import '../model_surat.dart';
import 'bersama.dart';
import 'surat_buat.dart';
import 'surat_detail.dart';

/// Tab Surat: arsip berpaginasi + filter panel
/// (kata, jenis, status, rentang tanggal), ekspor CSV,
/// tombol buat surat sesuai izin surat.tambah.
class LayarSurat extends StatefulWidget {
  const LayarSurat({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarSurat> createState() => _LayarSuratState();
}

class _LayarSuratState extends State<LayarSurat> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisSurat> _items = const [];
  List<Pilihan> _jenis = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  bool _sibukEkspor = false;
  String? _galat;

  Map<String, String?> _filter = const {};

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('surat.tambah');
  bool get _bolehEkspor => widget.keadaan.sesi!.punyaIzin('surat.ekspor');
  int get _jumlahFilter =>
      _filter.values.where((v) => v != null && v.isNotEmpty).length;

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
      final hasil = await widget.keadaan.api.arsipSurat(filter: _filterKirim);
      if (!mounted) return;
      setState(() {
        _items = hasil.halaman.items;
        _jenis = hasil.jenis;
        _halaman = hasil.halaman.halaman;
        _total = hasil.halaman.total;
        _adaLagi = hasil.halaman.adaLagi;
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
      final hasil = await widget.keadaan.api.arsipSurat(
        filter: _filterKirim,
        halaman: _halaman + 1,
      );
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...hasil.halaman.items];
        _halaman = hasil.halaman.halaman;
        _adaLagi = hasil.halaman.adaLagi;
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

  String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  Future<void> _bukaFilter() async {
    var filter = Map<String, String?>.of(_filter);
    final hasil = await showModalBottomSheet<Map<String, String?>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          Future<void> pilihTanggal(String kunci, String label) async {
            final awal = DateTime.tryParse(filter[kunci] ?? '');
            final dipilih = await showDatePicker(
              context: context,
              initialDate: awal ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(DateTime.now().year + 5),
              helpText: label,
            );
            if (dipilih != null) {
              setState(() => filter = {...filter, kunci: _iso(dipilih)});
            }
          }

          Widget kolomTanggal(String kunci, String label) => InkWell(
            onTap: () => pilihTanggal(kunci, label),
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                suffixIcon: filter[kunci] == null
                    ? const Icon(Icons.calendar_month_rounded)
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () =>
                            setState(() => filter = {...filter, kunci: null}),
                      ),
              ),
              child: Text(
                filter[kunci] == null
                    ? 'Semua tanggal'
                    : tanggalTampil(filter[kunci]),
              ),
            ),
          );

          return SafeArea(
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
                          'Saring arsip surat',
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
                    label: 'Jenis surat',
                    wajib: false,
                    nilai: int.tryParse(filter['jenis_surat_id'] ?? ''),
                    pilihan: _jenis,
                    onChanged: (id) => setState(
                      () => filter = {
                        ...filter,
                        'jenis_surat_id': id?.toString(),
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  PilihanDropdown(
                    label: 'Status',
                    wajib: false,
                    nilai: switch (filter['status']) {
                      'terbit' => 1,
                      'dibatalkan' => 2,
                      _ => null,
                    },
                    pilihan: const [
                      Pilihan(1, 'Terbit'),
                      Pilihan(2, 'Dibatalkan'),
                    ],
                    onChanged: (id) => setState(
                      () => filter = {
                        ...filter,
                        'status': switch (id) {
                          1 => 'terbit',
                          2 => 'dibatalkan',
                          _ => null,
                        },
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: kolomTanggal('dari', 'Dari tanggal')),
                      const SizedBox(width: 14),
                      Expanded(child: kolomTanggal('sampai', 'Sampai tanggal')),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, filter),
                    child: const Text('Terapkan saringan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (hasil != null) {
      setState(() => _filter = hasil);
      await _muat();
    }
  }

  Future<void> _ekspor() async {
    setState(() => _sibukEkspor = true);
    try {
      final berkas = await widget.keadaan.api.eksporSurat(_filterKirim);
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibukEkspor = false);
    }
  }

  Future<void> _buat() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarBuatSurat(keadaan: widget.keadaan),
      ),
    );
    if (berubah == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Surat'),
        actions: [
          if (_bolehEkspor)
            IconButton(
              tooltip: 'Ekspor arsip (CSV)',
              onPressed: _sibukEkspor ? null : _ekspor,
              icon: const Icon(Icons.download_rounded),
            ),
        ],
      ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: _buat,
              icon: const Icon(Icons.note_add_rounded),
              label: const Text('Buat surat'),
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
                      hintText: 'Cari nomor atau nama warga…',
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
                  '$_total surat di arsip',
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
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat arsip surat…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.markunread_mailbox_outlined,
        judul: 'Tidak ada surat',
        keterangan: _kontrolCari.text.trim().isEmpty && _jumlahFilter == 0
            ? 'Arsip masih kosong. Buat surat pertama lewat tombol Buat surat.'
            : 'Tidak ada surat yang cocok dengan pencarian/saringan ini.',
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
          final s = _items[i];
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
                  color:
                      (s.dibatalkan
                              ? tema.colorScheme.error
                              : const Color(0xFF0E9F8A))
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  s.dibatalkan
                      ? Icons.cancel_outlined
                      : Icons.markunread_mailbox_rounded,
                  color: s.dibatalkan
                      ? tema.colorScheme.error
                      : const Color(0xFF0E9F8A),
                ),
              ),
              title: Text(
                s.jenisNama ?? 'Surat',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  if (s.nomorLengkap != null) s.nomorLengkap!,
                  if (s.namaWarga != null)
                    s.sumberManual
                        ? '${s.namaWarga} (belum tercatat)'
                        : s.namaWarga!,
                  tanggalTampil(s.tanggalTerbit),
                  s.statusLabel,
                ].join(' · '),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: tema.colorScheme.outline,
              ),
              onTap: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LayarDetailSurat(
                      keadaan: widget.keadaan,
                      suratId: s.id,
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
