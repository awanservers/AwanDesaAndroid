import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_kependudukan.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import 'bersama.dart';
import 'penduduk_detail.dart';

/// Daftar keluarga: cari nama kepala/alamat/nomor KK lengkap
/// via POST (hasil tersamar), saring wilayah, cetak PDF.
class LayarKeluarga extends StatefulWidget {
  const LayarKeluarga({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarKeluarga> createState() => _LayarKeluargaState();
}

class _LayarKeluargaState extends State<LayarKeluarga> {
  final _kontrolCari = TextEditingController();
  Timer? _tunda;
  List<BarisKeluarga> _items = const [];
  int _halaman = 1;
  int _total = 0;
  bool _adaLagi = false;
  bool _memuat = true;
  bool _memuatLagi = false;
  bool _sibukBerkas = false;
  String? _galat;
  Map<String, String?> _filter = const {};
  List<WilayahDusun> _pohon = const [];

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('keluarga.tambah');
  int get _jumlahFilter =>
      _filter.values.where((v) => v != null && v.isNotEmpty).length;

  @override
  void initState() {
    super.initState();
    _muat();
    widget.keadaan.api
        .wilayah()
        .then((pohon) {
          if (mounted) setState(() => _pohon = pohon);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _kontrolCari.dispose();
    super.dispose();
  }

  Future<Halaman<BarisKeluarga>> _ambil(int halaman) {
    final q = _kontrolCari.text.trim();
    if (q.isEmpty) {
      return widget.keadaan.api.daftarKeluarga(
        filter: _filter,
        halaman: halaman,
      );
    }
    return widget.keadaan.api.cariKeluarga(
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

  Future<void> _bukaFilter() async {
    var filter = Map<String, String?>.of(_filter);
    final hasil = await showModalBottomSheet<Map<String, String?>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saring keluarga',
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
                PemilihWilayah(
                  pohon: _pohon,
                  bolehKosong: true,
                  dusunId: int.tryParse(filter['dusun_id'] ?? ''),
                  rwId: int.tryParse(filter['rw_id'] ?? ''),
                  rtId: int.tryParse(filter['rt_id'] ?? ''),
                  onChanged: (d, r, t) => setState(
                    () => filter = {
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

  Future<void> _cetak() async {
    setState(() => _sibukBerkas = true);
    try {
      final berkas = await widget.keadaan.api.cetakKeluarga(_filter);
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibukBerkas = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keluarga'),
        actions: [
          IconButton(
            tooltip: 'Cetak daftar (PDF)',
            onPressed: _sibukBerkas ? null : _cetak,
            icon: const Icon(Icons.print_rounded),
          ),
        ],
      ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        LayarFormulirKeluarga(keadaan: widget.keadaan),
                  ),
                );
                if (berubah == true) await _muat();
              },
              icon: const Icon(Icons.group_add_rounded),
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
                    onChanged: (_) {
                      _tunda?.cancel();
                      _tunda = Timer(const Duration(milliseconds: 450), _muat);
                    },
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari kepala, alamat, atau nomor KK…',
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
                    tooltip: 'Saring wilayah',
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
                  '$_total keluarga',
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
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    if (_items.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.family_restroom_rounded,
        judul: 'Tidak ada keluarga',
        keterangan: _kontrolCari.text.trim().isEmpty && _jumlahFilter == 0
            ? 'Belum ada data keluarga. Tambahkan lewat tombol Tambah.'
            : 'Tidak ada yang cocok. Nomor KK hanya ketemu bila '
                  'ditulis lengkap 16 digit.',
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
                  color: tema.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.family_restroom_rounded,
                  color: tema.colorScheme.primary,
                ),
              ),
              title: Text(
                k.kepala ?? 'Belum ada kepala keluarga',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  'KK ${k.nomorKkMasked ?? '-'}',
                  '${k.jumlahAnggota} anggota',
                  if (k.wilayah.isNotEmpty) k.wilayah,
                  if (k.tanpaKepalaSejak != null)
                    'tanpa kepala sejak ${tanggalTampil(k.tanpaKepalaSejak)}',
                ].join(' · '),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: tema.colorScheme.outline,
              ),
              onTap: () async {
                final berubah = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LayarDetailKeluarga(
                      keadaan: widget.keadaan,
                      keluargaId: k.id,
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

/// Detail keluarga: KK utuh hanya di sini, kepala anggota pertama.
class LayarDetailKeluarga extends StatefulWidget {
  const LayarDetailKeluarga({
    super.key,
    required this.keadaan,
    required this.keluargaId,
  });

  final KeadaanApp keadaan;
  final int keluargaId;

  @override
  State<LayarDetailKeluarga> createState() => _LayarDetailKeluargaState();
}

class _LayarDetailKeluargaState extends State<LayarDetailKeluarga> {
  DetailKeluarga? _detail;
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

  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('keluarga.ubah');
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('keluarga.hapus');
  bool get _bolehLihatPenduduk =>
      widget.keadaan.sesi!.punyaIzin('penduduk.lihat');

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
      final detail = await widget.keadaan.api.detailKeluarga(widget.keluargaId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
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

  Future<void> _hapus() async {
    final alasan = await dialogAlasanHapus(
      context,
      judul: 'Hapus keluarga?',
      keterangan:
          'Keluarga ${_detail!.baris.kepala ?? ''} akan dihapus. '
          'Anggotanya tetap tercatat sebagai penduduk tanpa keluarga. '
          'Tindakan ini tercatat di log aktivitas panel.',
    );
    if (alasan == null || !mounted) return;
    try {
      await widget.keadaan.api.hapusKeluarga(
        widget.keluargaId,
        alasan: alasan,
        versi: _detail!.baris.versi,
      );
      if (!mounted) return;
      tampilPesan(context, 'Data keluarga dihapus.');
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
          title: const Text('Detail keluarga'),
          actions: [
            if (_bolehUbah && d != null)
              IconButton(
                tooltip: 'Ubah',
                icon: const Icon(Icons.edit_rounded),
                onPressed: () async {
                  final berubah = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => LayarFormulirKeluarga(
                        keadaan: widget.keadaan,
                        awal: d,
                      ),
                    ),
                  );
                  if (berubah == true) {
                    _berubah = true;
                    await _muat();
                  }
                },
              ),
            if (_bolehHapus && d != null)
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: _hapus,
              ),
          ],
        ),
        body: _memuat
            ? const KeadaanMemuat()
            : _galat != null
            ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
            : RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            BarisDetail('Nomor KK', d!.nomorKk),
                            BarisDetail('Kepala keluarga', d.baris.kepala),
                            BarisDetail('Alamat', d.baris.alamat),
                            BarisDetail('Wilayah', d.baris.wilayah),
                            BarisDetail(
                              'Domisili luar desa',
                              d.baris.domisiliLuar ? 'Ya' : 'Tidak',
                            ),
                            BarisDetail(
                              'Jumlah anggota',
                              '${d.baris.jumlahAnggota} orang',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const JudulKelompok('Anggota keluarga'),
                    if (d.anggota.isEmpty)
                      const KeadaanKosong(
                        ikon: Icons.group_off_rounded,
                        judul: 'Belum ada anggota',
                        keterangan: 'Tambahkan anggota lewat tombol Ubah.',
                      )
                    else
                      for (final a in d.anggota) ...[
                        Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: tema.colorScheme.primary
                                  .withValues(alpha: 0.12),
                              child: Icon(
                                a.kepala
                                    ? Icons.star_rounded
                                    : Icons.person_rounded,
                                color: tema.colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              a.nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              [
                                if (a.kepala) 'Kepala keluarga',
                                if (a.hubunganKeluarga != null)
                                  a.hubunganKeluarga!,
                                if (a.nikMasked != null) 'NIK ${a.nikMasked}',
                                if (a.statusAktif != 'aktif')
                                  statusAktifLabel(a.statusAktif),
                              ].join(' · '),
                            ),
                            trailing: _bolehLihatPenduduk
                                ? Icon(
                                    Icons.chevron_right_rounded,
                                    color: tema.colorScheme.outline,
                                  )
                                : null,
                            onTap: _bolehLihatPenduduk
                                ? () async {
                                    final berubah = await Navigator.of(context)
                                        .push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) => LayarDetailPenduduk(
                                              keadaan: widget.keadaan,
                                              pendudukId: a.id,
                                            ),
                                          ),
                                        );
                                    if (berubah == true) {
                                      _berubah = true;
                                      await _muat();
                                    }
                                  }
                                : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}

/// Formulir tambah/ubah keluarga: KK, alamat, wilayah, anggota
/// dari autocomplete, kepala dipilih dari anggota.
class LayarFormulirKeluarga extends StatefulWidget {
  const LayarFormulirKeluarga({super.key, required this.keadaan, this.awal});

  final KeadaanApp keadaan;
  final DetailKeluarga? awal;

  @override
  State<LayarFormulirKeluarga> createState() => _LayarFormulirKeluargaState();
}

class _LayarFormulirKeluargaState extends State<LayarFormulirKeluarga> {
  final _nomorKk = TextEditingController();
  final _alamat = TextEditingController();
  final _cariAnggota = TextEditingController();
  Timer? _tunda;
  int? _dusunId, _rwId, _rtId;
  bool _domisiliLuar = false;
  final List<CalonAnggota> _anggota = [];
  int? _kepalaId;
  List<CalonAnggota> _hasilCari = const [];
  bool _mencari = false;
  List<WilayahDusun> _pohon = const [];
  bool _memuatPilihan = true;
  bool _menyimpan = false;
  Map<String, List<String>> _galat = const {};

  bool get _ubah => widget.awal != null;
  String? _galatKolom(String kolom) => _galat[kolom]?.firstOrNull;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    if (a != null) {
      _nomorKk.text = a.nomorKk ?? '';
      _alamat.text = a.baris.alamat ?? '';
      _dusunId = a.baris.dusunId;
      _rwId = a.baris.rwId;
      _rtId = a.baris.rtId;
      _domisiliLuar = a.baris.domisiliLuar;
      _kepalaId = a.kepalaKeluargaId;
      _anggota.addAll(
        a.anggota.map(
          (m) => CalonAnggota(
            id: m.id,
            nama: m.nama,
            nikMasked: m.nikMasked,
            sudahAnggota: true,
          ),
        ),
      );
    }
    widget.keadaan.api
        .wilayah()
        .then((pohon) {
          if (mounted) {
            setState(() {
              _pohon = pohon;
              _memuatPilihan = false;
            });
          }
        })
        .catchError((_) {
          if (mounted) setState(() => _memuatPilihan = false);
        });
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _nomorKk.dispose();
    _alamat.dispose();
    _cariAnggota.dispose();
    super.dispose();
  }

  void _cariBerubah(String q) {
    _tunda?.cancel();
    if (q.trim().length < 2) {
      setState(() => _hasilCari = const []);
      return;
    }
    _tunda = Timer(const Duration(milliseconds: 450), () async {
      setState(() => _mencari = true);
      try {
        final hasil = await widget.keadaan.api.cariCalonAnggota(
          q.trim(),
          keluargaId: widget.awal?.baris.id,
        );
        if (mounted) {
          setState(() {
            _hasilCari = hasil
                .where((c) => !_anggota.any((a) => a.id == c.id))
                .toList();
            _mencari = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _mencari = false);
      }
    });
  }

  Future<void> _simpan() async {
    setState(() {
      _menyimpan = true;
      _galat = const {};
    });
    final body = <String, dynamic>{
      if (_nomorKk.text.trim().isNotEmpty) 'nomor_kk': _nomorKk.text.trim(),
      'kepala_keluarga_id': _kepalaId,
      'alamat': _alamat.text.trim(),
      'dusun_id': _dusunId,
      'rw_id': _rwId,
      'rt_id': _rtId,
      'domisili_luar': _domisiliLuar,
      'anggota_ids': _anggota.map((a) => a.id).toList(),
      if (_ubah) 'versi': widget.awal!.baris.versi,
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahKeluarga(widget.awal!.baris.id, body);
      } else {
        await widget.keadaan.api.tambahKeluarga(body);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Data keluarga diperbarui.' : 'Keluarga ditambahkan.',
      );
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galat = e.errors ?? const {};
      });
      if (e.errors == null) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah keluarga' : 'Tambah keluarga')),
      body: _memuatPilihan
          ? const KeadaanMemuat(pesan: 'Memuat pilihan formulir…')
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                TextField(
                  controller: _nomorKk,
                  keyboardType: TextInputType.number,
                  maxLength: 16,
                  decoration: InputDecoration(
                    labelText: 'Nomor KK (boleh kosong)',
                    errorText: _galatKolom('nomor_kk'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _alamat,
                  decoration: InputDecoration(
                    labelText: 'Alamat',
                    errorText: _galatKolom('alamat'),
                  ),
                ),
                const SizedBox(height: 14),
                PemilihWilayah(
                  pohon: _pohon,
                  dusunId: _dusunId,
                  rwId: _rwId,
                  rtId: _rtId,
                  galatDusun: _galatKolom('dusun_id'),
                  galatRw: _galatKolom('rw_id'),
                  galatRt: _galatKolom('rt_id'),
                  onChanged: (d, r, t) => setState(() {
                    _dusunId = d;
                    _rwId = r;
                    _rtId = t;
                  }),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Domisili di luar desa'),
                  value: _domisiliLuar,
                  onChanged: (v) => setState(() => _domisiliLuar = v),
                ),
                const JudulKelompok('Anggota keluarga'),
                Text(
                  'Cari penduduk aktif yang belum berkeluarga, lalu '
                  'tandai siapa kepala keluarganya.',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _cariAnggota,
                  onChanged: _cariBerubah,
                  decoration: InputDecoration(
                    labelText: 'Tambah anggota',
                    hintText: 'Cari nama atau NIK lengkap…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _mencari
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                    errorText: _galatKolom('anggota_ids'),
                  ),
                ),
                for (final c in _hasilCari)
                  ListTile(
                    leading: const Icon(Icons.person_add_alt_rounded),
                    title: Text(c.nama),
                    subtitle: Text('NIK ${c.nikMasked ?? '-'}'),
                    onTap: () => setState(() {
                      _anggota.add(c);
                      _kepalaId ??= c.id;
                      _hasilCari = _hasilCari
                          .where((x) => x.id != c.id)
                          .toList();
                      _cariAnggota.clear();
                    }),
                  ),
                const SizedBox(height: 12),
                if (_anggota.isEmpty)
                  const KeadaanKosong(
                    ikon: Icons.group_off_rounded,
                    judul: 'Belum ada anggota',
                    keterangan: 'Minimal kepala keluarga harus jadi anggota.',
                  )
                else
                  for (final a in _anggota) ...[
                    Card(
                      child: ListTile(
                        leading: IconButton(
                          tooltip: _kepalaId == a.id
                              ? 'Kepala keluarga'
                              : 'Jadikan kepala keluarga',
                          icon: Icon(
                            _kepalaId == a.id
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: _kepalaId == a.id
                                ? tema.colorScheme.primary
                                : tema.colorScheme.outline,
                          ),
                          onPressed: () => setState(() => _kepalaId = a.id),
                        ),
                        title: Text(
                          a.nama,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (_kepalaId == a.id) 'Kepala keluarga',
                            'NIK ${a.nikMasked ?? '-'}',
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Keluarkan dari daftar',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            _anggota.removeWhere((x) => x.id == a.id);
                            if (_kepalaId == a.id) {
                              _kepalaId = _anggota.firstOrNull?.id;
                            }
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                if (_galatKolom('kepala_keluarga_id') != null)
                  Text(
                    _galatKolom('kepala_keluarga_id')!,
                    style: TextStyle(color: tema.colorScheme.error),
                  ),
                if (_galatKolom('versi') != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _galatKolom('versi')!,
                    style: TextStyle(color: tema.colorScheme.error),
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
                  label: Text(
                    _menyimpan
                        ? 'Menyimpan…'
                        : (_ubah ? 'Simpan perubahan' : 'Tambah keluarga'),
                  ),
                ),
              ],
            ),
    );
  }
}
