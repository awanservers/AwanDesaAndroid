import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_layanan.dart';
import '../keadaan.dart';
import '../model_layanan.dart';
import 'bersama.dart';
import 'pengaduan_detail.dart';

/// Tab Pengaduan: daftar + filter status/kategori/kata,
/// cetak PDF filter. HP/isi tidak tampil di daftar.
/// Pengaduan masuk dari form publik web; tidak ada buat.
class LayarPengaduan extends StatefulWidget {
  const LayarPengaduan({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarPengaduan> createState() => _LayarPengaduanState();
}

class _LayarPengaduanState extends State<LayarPengaduan> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisPengaduan> _items = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  bool _sibukCetak = false;
  String? _galat;

  String? _status;
  String? _kategori;

  Map<String, String?> get _filterKirim => {
    'q': _kontrolCari.text.trim(),
    'status': _status,
    'kategori': _kategori,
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
      final hasil = await widget.keadaan.api.daftarPengaduan(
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
      final hasil = await widget.keadaan.api.daftarPengaduan(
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
    var kategori = _kategori;
    final hasil = await showModalBottomSheet<String?>(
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
                        'Saring pengaduan',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => kategori = null),
                      child: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PilihanTeksDropdown(
                  label: 'Kategori',
                  wajib: false,
                  nilai: kategori,
                  pilihan: kategoriPengaduan,
                  onChanged: (v) => setState(() => kategori = v),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, kategori ?? ''),
                  child: const Text('Terapkan saringan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (hasil != null) {
      setState(() => _kategori = hasil.isEmpty ? null : hasil);
      await _muat();
    }
  }

  Future<void> _cetak() async {
    setState(() => _sibukCetak = true);
    try {
      final berkas = await widget.keadaan.api.cetakPengaduan(_filterKirim);
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibukCetak = false);
    }
  }

  Color _warnaStatus(ThemeData tema, String status) => switch (status) {
    'baru' => const Color(0xFFE67E22),
    'diproses' => const Color(0xFF0A5CAB),
    'selesai' => const Color(0xFF2E7D5B),
    _ => tema.colorScheme.outline,
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaduan'),
        actions: [
          IconButton(
            tooltip: 'Cetak daftar (PDF)',
            onPressed: _sibukCetak ? null : _cetak,
            icon: const Icon(Icons.print_rounded),
          ),
        ],
      ),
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
                      hintText: 'Cari judul atau nama pengadu…',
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
                  isLabelVisible: _kategori != null,
                  label: const Text('1'),
                  child: IconButton.filledTonal(
                    tooltip: 'Saring kategori',
                    onPressed: _bukaFilter,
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
                for (final s in statusPengaduan) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _status == s.nilai,
                    onSelected: (_) {
                      setState(() => _status = s.nilai);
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
                  '$_total pengaduan',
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
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat pengaduan…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      final tersaring =
          _kontrolCari.text.trim().isNotEmpty ||
          _status != null ||
          _kategori != null;
      return KeadaanKosong(
        ikon: Icons.campaign_outlined,
        judul: 'Tidak ada pengaduan',
        keterangan: tersaring
            ? 'Tidak ada pengaduan yang cocok dengan pencarian/saringan ini.'
            : 'Belum ada pengaduan warga yang masuk dari website desa.',
      );
    }
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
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
          final warna = _warnaStatus(tema, p.status);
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
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.campaign_rounded, color: warna),
              ),
              title: Text(
                p.judul,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  p.nama,
                  if (p.kategoriLabel != null) p.kategoriLabel!,
                  tanggalTampil(p.dibuatPada),
                  if (p.adaFoto) 'Ada foto',
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Lencana(p.statusLabel ?? p.status, warna: warna),
              onTap: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LayarDetailPengaduan(
                      keadaan: widget.keadaan,
                      pengaduanId: p.id,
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
