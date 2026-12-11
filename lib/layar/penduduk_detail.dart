import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_kependudukan.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import 'bersama.dart';
import 'penduduk_formulir.dart';

/// Detail penduduk (NIK/KK utuh hanya di sini) + riwayat
/// peristiwa: catat dan koreksi beralasan.
class LayarDetailPenduduk extends StatefulWidget {
  const LayarDetailPenduduk({
    super.key,
    required this.keadaan,
    required this.pendudukId,
  });

  final KeadaanApp keadaan;
  final int pendudukId;

  @override
  State<LayarDetailPenduduk> createState() => _LayarDetailPendudukState();
}

class _LayarDetailPendudukState extends State<LayarDetailPenduduk> {
  DetailPenduduk? _detail;
  RiwayatPeristiwa? _riwayat;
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

  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('penduduk.ubah');
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('penduduk.hapus');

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
      final detail = await widget.keadaan.api.detailPenduduk(widget.pendudukId);
      final riwayat = await widget.keadaan.api.riwayatPeristiwa(
        widget.pendudukId,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _riwayat = riwayat;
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

  Future<void> _ubah() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LayarFormulirPenduduk(keadaan: widget.keadaan, awal: _detail),
      ),
    );
    if (berubah == true) {
      _berubah = true;
      await _muat();
    }
  }

  Future<void> _hapus() async {
    final alasan = await dialogAlasanHapus(
      context,
      judul: 'Hapus penduduk?',
      keterangan:
          'Data ${_detail!.nama} akan dihapus dari daftar penduduk. '
          'Tindakan ini tercatat di log aktivitas panel.',
    );
    if (alasan == null || !mounted) return;
    try {
      await widget.keadaan.api.hapusPenduduk(
        widget.pendudukId,
        alasan: alasan,
        versi: _detail!.versi,
      );
      if (!mounted) return;
      tampilPesan(context, 'Data penduduk dihapus.');
      _kembali(true);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  Future<void> _catatPeristiwa() async {
    final berubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormulirPeristiwa(
        keadaan: widget.keadaan,
        pendudukId: widget.pendudukId,
        riwayat: _riwayat!,
      ),
    );
    if (berubah == true) {
      _berubah = true;
      await _muat();
    }
  }

  Future<void> _koreksi(Peristiwa p) async {
    final berubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormulirKoreksi(
        keadaan: widget.keadaan,
        pendudukId: widget.pendudukId,
        peristiwa: p,
      ),
    );
    if (berubah == true) {
      _berubah = true;
      await _muat();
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
          title: const Text('Detail penduduk'),
          actions: [
            if (_bolehUbah && d != null)
              IconButton(
                tooltip: 'Ubah',
                onPressed: _ubah,
                icon: const Icon(Icons.edit_rounded),
              ),
            if (_bolehHapus && d != null)
              IconButton(
                tooltip: 'Hapus',
                onPressed: _hapus,
                icon: const Icon(Icons.delete_outline_rounded),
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
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: tema.colorScheme.primary
                                .withValues(alpha: 0.12),
                            backgroundImage: d!.fotoUrl == null
                                ? null
                                : NetworkImage(
                                    d.fotoUrl!,
                                    headers: {
                                      if (widget.keadaan.api.token != null)
                                        'Authorization':
                                            'Bearer ${widget.keadaan.api.token}',
                                    },
                                  ),
                            child: d.fotoUrl == null
                                ? Icon(
                                    Icons.person_rounded,
                                    size: 52,
                                    color: tema.colorScheme.primary,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            d.nama,
                            textAlign: TextAlign.center,
                            style: tema.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Chip(
                            avatar: Icon(
                              d.statusAktif == 'aktif'
                                  ? Icons.check_circle_rounded
                                  : Icons.info_rounded,
                              size: 18,
                            ),
                            label: Text(statusAktifLabel(d.statusAktif)),
                          ),
                        ],
                      ),
                    ),
                    const JudulKelompok('Identitas'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            BarisDetail('NIK', d.nik),
                            BarisDetail('Nomor KK', d.nomorKk),
                            BarisDetail(
                              'Jenis kelamin',
                              d.jenisKelamin == 'L'
                                  ? 'Laki-laki'
                                  : d.jenisKelamin == 'P'
                                  ? 'Perempuan'
                                  : null,
                            ),
                            BarisDetail('Tempat lahir', d.tempatLahir),
                            BarisDetail(
                              'Tanggal lahir',
                              tanggalTampil(d.tanggalLahir),
                            ),
                            BarisDetail('Agama', d.teks('agama')),
                            BarisDetail('Pendidikan', d.teks('pendidikan')),
                            BarisDetail('Pekerjaan', d.teks('pekerjaan')),
                            BarisDetail(
                              'Status perkawinan',
                              d.teks('status_perkawinan'),
                            ),
                            BarisDetail(
                              'Hubungan keluarga',
                              d.teks('hubungan_keluarga'),
                            ),
                            BarisDetail(
                              'Status domisili',
                              d.teks('status_domisili'),
                            ),
                            BarisDetail(
                              'Golongan darah',
                              d.teks('golongan_darah'),
                            ),
                            BarisDetail('Disabilitas', d.teks('disabilitas')),
                          ],
                        ),
                      ),
                    ),
                    const JudulKelompok('Domisili & keluarga'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            BarisDetail(
                              'Kepala keluarga',
                              (d.keluargaTerpilih?['kepala'] as String?),
                            ),
                            BarisDetail('Alamat', d.teks('alamat')),
                            BarisDetail('Wilayah', d.wilayah),
                            BarisDetail(
                              'Domisili luar desa',
                              d.domisiliLuar ? 'Ya' : 'Tidak',
                            ),
                            BarisDetail(
                              'Punya KTP',
                              d.punyaKtp ? 'Ya' : 'Tidak',
                            ),
                            BarisDetail('Punya KK', d.punyaKk ? 'Ya' : 'Tidak'),
                            BarisDetail('Nama ayah', d.teks('nama_ayah')),
                            BarisDetail('Nama ibu', d.teks('nama_ibu')),
                            BarisDetail('Telepon', d.teks('telepon')),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: JudulKelompok('Riwayat peristiwa'),
                        ),
                        if (_bolehUbah &&
                            _riwayat != null &&
                            _riwayat!.statusAktif != 'meninggal')
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              onPressed: _catatPeristiwa,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Catat'),
                            ),
                          ),
                      ],
                    ),
                    if (_riwayat == null || _riwayat!.riwayat.isEmpty)
                      const KeadaanKosong(
                        ikon: Icons.history_rounded,
                        judul: 'Belum ada peristiwa',
                        keterangan:
                            'Kelahiran, kematian, pindah, dan perubahan '
                            'data penting tercatat di sini.',
                      )
                    else
                      for (final p in _riwayat!.riwayat) ...[
                        Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Icon(
                              p.dibatalkan
                                  ? Icons.cancel_rounded
                                  : Icons.event_note_rounded,
                              color: p.dibatalkan
                                  ? tema.colorScheme.error
                                  : tema.colorScheme.primary,
                            ),
                            title: Text(
                              p.dibatalkan
                                  ? '${p.label} (dibatalkan)'
                                  : p.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              [
                                tanggalTampil(p.tanggal),
                                if (p.keterangan != null) p.keterangan!,
                                if (p.dicatatOleh != null)
                                  'oleh ${p.dicatatOleh}',
                                if (p.alasanKoreksi != null)
                                  'Koreksi: ${p.alasanKoreksi}',
                              ].join(' · '),
                            ),
                            trailing: _bolehUbah
                                ? IconButton(
                                    tooltip: 'Koreksi',
                                    icon: const Icon(Icons.edit_note_rounded),
                                    onPressed: () => _koreksi(p),
                                  )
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

/// Formulir catat peristiwa; jenis mengikuti status seperti panel.
class _FormulirPeristiwa extends StatefulWidget {
  const _FormulirPeristiwa({
    required this.keadaan,
    required this.pendudukId,
    required this.riwayat,
  });

  final KeadaanApp keadaan;
  final int pendudukId;
  final RiwayatPeristiwa riwayat;

  @override
  State<_FormulirPeristiwa> createState() => _FormulirPeristiwaState();
}

class _FormulirPeristiwaState extends State<_FormulirPeristiwa> {
  static const _label = {
    'lahir': 'Kelahiran',
    'meninggal': 'Meninggal dunia',
    'pindah_datang': 'Pindah datang',
    'pindah_keluar': 'Pindah keluar',
    'perubahan_data': 'Perubahan data penting',
  };

  static const _kolomPerubahan = <(String, String)>[
    ('nama', 'Nama'),
    ('nik', 'NIK'),
    ('jenis_kelamin', 'Jenis kelamin (L/P)'),
    ('tempat_lahir', 'Tempat lahir'),
    ('tanggal_lahir', 'Tanggal lahir (YYYY-MM-DD)'),
    ('alamat', 'Alamat'),
    ('telepon', 'Telepon'),
    ('nama_ayah', 'Nama ayah'),
    ('nama_ibu', 'Nama ibu'),
  ];

  String? _jenis;
  DateTime _tanggal = DateTime.now();
  final _keterangan = TextEditingController();
  final _tambahan = TextEditingController(); // sebab/tujuan/asal
  String _kolom = 'nama';
  final _nilaiBaru = TextEditingController();
  int? _penggantiId;
  bool _menyimpan = false;
  Map<String, List<String>> _galat = const {};

  List<String> get _jenisTersedia {
    final dasar = switch (widget.riwayat.statusAktif) {
      'aktif' => ['lahir', 'meninggal', 'pindah_keluar', 'perubahan_data'],
      'pindah' => ['pindah_datang', 'meninggal', 'perubahan_data'],
      _ => <String>[],
    };
    return dasar
        .where((j) => !(j == 'lahir' && widget.riwayat.sudahLahir))
        .toList();
  }

  String? get _labelTambahan => switch (_jenis) {
    'meninggal' => 'Sebab meninggal',
    'pindah_keluar' => 'Tujuan pindah',
    'pindah_datang' => 'Asal pindah',
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _jenis = _jenisTersedia.firstOrNull;
  }

  @override
  void dispose() {
    _keterangan.dispose();
    _tambahan.dispose();
    _nilaiBaru.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_jenis == null) return;
    setState(() {
      _menyimpan = true;
      _galat = const {};
    });
    final iso =
        '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}';
    final body = <String, dynamic>{
      'jenis': _jenis,
      'tanggal': iso,
      'versi': widget.riwayat.versiPenduduk,
      if (_keterangan.text.trim().isNotEmpty)
        'keterangan': _keterangan.text.trim(),
      if (_jenis == 'meninggal' && _tambahan.text.trim().isNotEmpty)
        'sebab': _tambahan.text.trim(),
      if (_jenis == 'pindah_keluar') 'tujuan': _tambahan.text.trim(),
      if (_jenis == 'pindah_datang' && _tambahan.text.trim().isNotEmpty)
        'asal': _tambahan.text.trim(),
      if (_penggantiId != null) 'kepala_pengganti_id': _penggantiId,
      if (_jenis == 'perubahan_data') ...{
        'perubahan_kolom': _kolom,
        'perubahan_nilai': _nilaiBaru.text.trim(),
      },
    };
    try {
      await widget.keadaan.api.catatPeristiwa(widget.pendudukId, body);
      if (!mounted) return;
      tampilPesan(context, 'Peristiwa dicatat.');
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
    final perluPengganti =
        widget.riwayat.adalahKepala &&
        (_jenis == 'meninggal' || _jenis == 'pindah_keluar');
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Catat peristiwa',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _jenis,
                decoration: InputDecoration(
                  labelText: 'Jenis peristiwa',
                  errorText: _galat['jenis']?.firstOrNull,
                ),
                items: [
                  for (final j in _jenisTersedia)
                    DropdownMenuItem(value: j, child: Text(_label[j] ?? j)),
                ],
                onChanged: (v) => setState(() => _jenis = v),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final hasil = await showDatePicker(
                    context: context,
                    initialDate: _tanggal,
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (hasil != null) setState(() => _tanggal = hasil);
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal peristiwa',
                    errorText: _galat['tanggal']?.firstOrNull,
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(
                    tanggalTampil(
                      '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
              ),
              if (_labelTambahan != null) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _tambahan,
                  decoration: InputDecoration(
                    labelText: _labelTambahan,
                    errorText:
                        _galat['tujuan']?.firstOrNull ??
                        _galat['sebab']?.firstOrNull ??
                        _galat['asal']?.firstOrNull,
                  ),
                ),
              ],
              if (_jenis == 'perubahan_data') ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _kolom,
                  decoration: const InputDecoration(
                    labelText: 'Data yang berubah',
                  ),
                  items: [
                    for (final (kolom, label) in _kolomPerubahan)
                      DropdownMenuItem(value: kolom, child: Text(label)),
                  ],
                  onChanged: (v) => setState(() => _kolom = v ?? 'nama'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nilaiBaru,
                  decoration: InputDecoration(
                    labelText: 'Nilai baru',
                    errorText: _galat[_kolom]?.firstOrNull,
                  ),
                ),
              ],
              if (perluPengganti) ...[
                const SizedBox(height: 14),
                PilihanDropdown(
                  label: 'Kepala keluarga pengganti',
                  wajib: false,
                  nilai: _penggantiId,
                  galat: _galat['kepala_pengganti_id']?.firstOrNull,
                  pilihan: widget.riwayat.calonPengganti
                      .map((c) => Pilihan(c.id, c.nama))
                      .toList(),
                  onChanged: (id) => setState(() => _penggantiId = id),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _keterangan,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _jenis == 'perubahan_data'
                      ? 'Alasan perubahan'
                      : 'Keterangan',
                  errorText: _galat['keterangan']?.firstOrNull,
                ),
              ),
              if (_galat['versi'] != null) ...[
                const SizedBox(height: 12),
                Text(
                  _galat['versi']!.first,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                child: Text(_menyimpan ? 'Menyimpan…' : 'Catat peristiwa'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formulir koreksi peristiwa beralasan (tercatat audit).
class _FormulirKoreksi extends StatefulWidget {
  const _FormulirKoreksi({
    required this.keadaan,
    required this.pendudukId,
    required this.peristiwa,
  });

  final KeadaanApp keadaan;
  final int pendudukId;
  final Peristiwa peristiwa;

  @override
  State<_FormulirKoreksi> createState() => _FormulirKoreksiState();
}

class _FormulirKoreksiState extends State<_FormulirKoreksi> {
  late DateTime _tanggal;
  late final TextEditingController _keterangan;
  final _alasan = TextEditingController();
  bool _dibatalkan = false;
  bool _menyimpan = false;
  Map<String, List<String>> _galat = const {};

  @override
  void initState() {
    super.initState();
    _tanggal = DateTime.tryParse(widget.peristiwa.tanggal) ?? DateTime.now();
    _keterangan = TextEditingController(
      text: widget.peristiwa.keterangan ?? '',
    );
    _dibatalkan = widget.peristiwa.dibatalkan;
  }

  @override
  void dispose() {
    _keterangan.dispose();
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() {
      _menyimpan = true;
      _galat = const {};
    });
    try {
      await widget.keadaan.api.koreksiPeristiwa(
        widget.pendudukId,
        widget.peristiwa.id,
        {
          'tanggal':
              '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}',
          'keterangan': _keterangan.text.trim(),
          'dibatalkan': _dibatalkan,
          'alasan_koreksi': _alasan.text.trim(),
          'versi': widget.peristiwa.versi,
        },
      );
      if (!mounted) return;
      tampilPesan(context, 'Koreksi tersimpan.');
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Koreksi ${widget.peristiwa.label.toLowerCase()}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final hasil = await showDatePicker(
                    context: context,
                    initialDate: _tanggal,
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (hasil != null) setState(() => _tanggal = hasil);
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal peristiwa',
                    errorText: _galat['tanggal']?.firstOrNull,
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(
                    tanggalTampil(
                      '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _keterangan,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Keterangan',
                  errorText: _galat['keterangan']?.firstOrNull,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Batalkan peristiwa ini'),
                subtitle: const Text(
                  'Akibatnya pada status penduduk dipulihkan server.',
                ),
                value: _dibatalkan,
                onChanged: (v) => setState(() => _dibatalkan = v),
              ),
              TextField(
                controller: _alasan,
                decoration: InputDecoration(
                  labelText: 'Alasan koreksi',
                  errorText: _galat['alasan_koreksi']?.firstOrNull,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                child: Text(_menyimpan ? 'Menyimpan…' : 'Simpan koreksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
