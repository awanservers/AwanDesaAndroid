import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';

Color warnaPerangkat(PerangkatDesaInfo p) {
  if (p.masaLewat) return const Color(0xFFB3261E);
  return p.status == 'aktif'
      ? const Color(0xFF2E7D5B)
      : const Color(0xFF5B7C99);
}

/// Perangkat Desa info saja: daftar + detail + foto.
/// Tambah/ubah/hapus hanya di panel web; tidak ada tombol
/// tulis di layar ini.
class LayarPerangkatDesa extends StatefulWidget {
  const LayarPerangkatDesa({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarPerangkatDesa> createState() => _LayarPerangkatDesaState();
}

class _LayarPerangkatDesaState extends State<LayarPerangkatDesa> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<PerangkatDesaInfo> _items = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  String? _galat;
  String? _status;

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
      final hasil = await widget.keadaan.api.daftarPerangkat(
        q: _kontrolCari.text.trim(),
        status: _status,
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
      final hasil = await widget.keadaan.api.daftarPerangkat(
        q: _kontrolCari.text.trim(),
        status: _status,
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

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat Desa')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: TextField(
              controller: _kontrolCari,
              onChanged: _cariBerubah,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama atau jabatan…',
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
                  ('aktif', 'Aktif'),
                  ('nonaktif', 'Nonaktif'),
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
                  '$_total perangkat · hanya lihat, ubah lewat panel web',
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
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat perangkat…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      final tersaring = _kontrolCari.text.trim().isNotEmpty || _status != null;
      return KeadaanKosong(
        ikon: Icons.badge_outlined,
        judul: 'Tidak ada perangkat',
        keterangan: tersaring
            ? 'Tidak ada perangkat yang cocok dengan pencarian/saringan ini.'
            : 'Data perangkat desa belum diisi di panel web.',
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
          final warna = warnaPerangkat(p);
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: FotoPrivat(
                    keadaan: widget.keadaan,
                    fotoUrl: p.fotoUrl,
                    tinggi: 52,
                    ikon: Icons.person_rounded,
                  ),
                ),
              ),
              title: Text(
                p.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  p.jabatan,
                  if (p.selesai != null) 's.d. ${tanggalTampil(p.selesai)}',
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Lencana(p.statusLabel, warna: warna),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LayarDetailPerangkat(
                    keadaan: widget.keadaan,
                    perangkatId: p.id,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Detail info perangkat desa. Tanpa tombol tulis.
class LayarDetailPerangkat extends StatefulWidget {
  const LayarDetailPerangkat({
    super.key,
    required this.keadaan,
    required this.perangkatId,
  });

  final KeadaanApp keadaan;
  final int perangkatId;

  @override
  State<LayarDetailPerangkat> createState() => _LayarDetailPerangkatState();
}

class _LayarDetailPerangkatState extends State<LayarDetailPerangkat> {
  PerangkatDesaInfo? _detail;
  bool _memuat = true;
  String? _galat;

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
      final d = await widget.keadaan.api.detailPerangkat(widget.perangkatId);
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

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final d = _detail;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail perangkat')),
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat perangkat…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 160,
                        height: 160,
                        child: FotoPrivat(
                          keadaan: widget.keadaan,
                          fotoUrl: d!.fotoUrl,
                          tinggi: 160,
                          ikon: Icons.person_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    d.nama,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    d.jabatan,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.titleMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Lencana(d.statusLabel, warna: warnaPerangkat(d)),
                  ),
                  if (d.masaLewat) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: tema.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: tema.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Masa jabatan perangkat ini sudah lewat'
                                '${d.selesai == null ? '' : ' pada '
                                          '${tanggalTampil(d.selesai)}'}. '
                                'Tidak ditampilkan sebagai perangkat yang '
                                'masih menjabat dan tidak dapat menjadi '
                                'penandatangan surat.',
                                style: TextStyle(
                                  color: tema.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const JudulKelompok('Masa jabatan'),
                  BarisDetail('Mulai menjabat', tanggalTampil(d.mulai)),
                  BarisDetail('Selesai menjabat', tanggalTampil(d.selesai)),
                  BarisDetail(
                    'Status',
                    d.status == 'aktif' ? 'Aktif' : 'Nonaktif',
                  ),
                  BarisDetail(
                    'Masih menjabat',
                    d.masihMenjabat ? 'Ya' : 'Tidak',
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Data perangkat desa hanya dapat diubah lewat '
                    'panel web desa.',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
