import 'dart:async';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_kependudukan.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import 'bersama.dart';

/// Formulir tambah/ubah penduduk lengkap (kolom panel).
/// Data penting (nama, NIK, jenis kelamin, tempat/tanggal lahir)
/// hanya berubah lewat peristiwa perubahan data saat ubah.
class LayarFormulirPenduduk extends StatefulWidget {
  const LayarFormulirPenduduk({super.key, required this.keadaan, this.awal});

  final KeadaanApp keadaan;

  /// Detail penduduk bila ubah; null bila tambah baru.
  final DetailPenduduk? awal;

  @override
  State<LayarFormulirPenduduk> createState() => _LayarFormulirPendudukState();
}

class _LayarFormulirPendudukState extends State<LayarFormulirPenduduk> {
  final _kunciForm = GlobalKey<FormState>();
  final _nik = TextEditingController();
  final _nama = TextEditingController();
  final _tempatLahir = TextEditingController();
  final _alamat = TextEditingController();
  final _namaAyah = TextEditingController();
  final _namaIbu = TextEditingController();
  final _telepon = TextEditingController();
  final _cariKeluarga = TextEditingController();
  Timer? _tunda;

  String? _jenisKelamin;
  DateTime? _tanggalLahir;
  int? _dusunId, _rwId, _rtId;
  final Map<String, int?> _kategori = {};
  bool _domisiliLuar = false;
  bool _punyaKtp = false;
  bool _punyaKk = false;
  PilihanKeluarga? _keluarga;
  List<PilihanKeluarga> _hasilKeluarga = const [];
  bool _mencariKeluarga = false;

  String? _fotoBaruPath;
  bool _hapusFoto = false;

  Map<String, List<Pilihan>> _pilihanKategori = const {};
  List<WilayahDusun> _pohon = const [];
  bool _memuatPilihan = true;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;
  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  static const _kolomKategori = <(String, String, bool)>[
    ('agama_id', 'Agama', true),
    ('pendidikan_id', 'Pendidikan', true),
    ('pekerjaan_id', 'Pekerjaan', true),
    ('status_perkawinan_id', 'Status perkawinan', true),
    ('hubungan_keluarga_id', 'Hubungan keluarga', true),
    ('status_domisili_id', 'Status domisili', true),
    ('golongan_darah_id', 'Golongan darah', false),
    ('disabilitas_id', 'Disabilitas', false),
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    if (a != null) {
      _nik.text = a.nik ?? '';
      _nama.text = a.nama;
      _tempatLahir.text = a.tempatLahir ?? '';
      _alamat.text = a.teks('alamat') ?? '';
      _namaAyah.text = a.teks('nama_ayah') ?? '';
      _namaIbu.text = a.teks('nama_ibu') ?? '';
      _telepon.text = a.teks('telepon') ?? '';
      _jenisKelamin = a.jenisKelamin;
      _tanggalLahir = DateTime.tryParse(a.tanggalLahir ?? '');
      _dusunId = a.angka('dusun_id');
      _rwId = a.angka('rw_id');
      _rtId = a.angka('rt_id');
      for (final (kolom, _, _) in _kolomKategori) {
        _kategori[kolom] = a.angka(kolom);
      }
      _domisiliLuar = a.domisiliLuar;
      _punyaKtp = a.punyaKtp;
      _punyaKk = a.punyaKk;
      final k = a.keluargaTerpilih;
      if (k != null) _keluarga = PilihanKeluarga.dariJson(k);
    }
    _muatPilihan();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    for (final c in [
      _nik,
      _nama,
      _tempatLahir,
      _alamat,
      _namaAyah,
      _namaIbu,
      _telepon,
      _cariKeluarga,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muatPilihan() async {
    try {
      final kategori = await widget.keadaan.api.pilihanKategori();
      final pohon = await widget.keadaan.api.wilayah();
      if (!mounted) return;
      setState(() {
        _pilihanKategori = kategori;
        _pohon = pohon;
        _memuatPilihan = false;
      });
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() => _memuatPilihan = false);
      await tanganiGalat(context, widget.keadaan, e);
    }
  }

  void _cariKeluargaBerubah(String q) {
    _tunda?.cancel();
    if (q.trim().length < 2) {
      setState(() => _hasilKeluarga = const []);
      return;
    }
    _tunda = Timer(const Duration(milliseconds: 450), () async {
      setState(() => _mencariKeluarga = true);
      try {
        final hasil = await widget.keadaan.api.cariKeluargaUntukFormulir(
          q.trim(),
        );
        if (mounted) {
          setState(() {
            _hasilKeluarga = hasil;
            _mencariKeluarga = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _mencariKeluarga = false);
      }
    });
  }

  void _pilihKeluarga(PilihanKeluarga k) {
    setState(() {
      _keluarga = k;
      _hasilKeluarga = const [];
      _cariKeluarga.clear();
      // Wilayah + alamat mengikuti KK bila formulir masih kosong.
      _dusunId ??= k.dusunId;
      _rwId ??= k.rwId;
      _rtId ??= k.rtId;
      if (_alamat.text.trim().isEmpty && k.alamat != null) {
        _alamat.text = k.alamat!;
      }
    });
  }

  Future<void> _pilihFoto(ImageSource sumber) async {
    final berkas = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (berkas != null && mounted) {
      setState(() {
        _fotoBaruPath = berkas.path;
        _hapusFoto = false;
      });
    }
  }

  Future<void> _pilihTanggal() async {
    final kini = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(kini.year - 30),
      firstDate: DateTime(1900),
      lastDate: kini,
      helpText: 'Tanggal lahir',
    );
    if (hasil != null) setState(() => _tanggalLahir = hasil);
  }

  String _isoTanggal(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    if (_tanggalLahir == null) {
      tampilPesan(context, 'Tanggal lahir wajib dipilih.');
      return;
    }
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final kolom = <String, String>{
      'nik': _nik.text.trim(),
      'nama': _nama.text.trim(),
      'jenis_kelamin': _jenisKelamin ?? '',
      'tempat_lahir': _tempatLahir.text.trim(),
      'tanggal_lahir': _isoTanggal(_tanggalLahir!),
      if (_keluarga != null) 'keluarga_id': '${_keluarga!.id}',
      if (_dusunId != null) 'dusun_id': '$_dusunId',
      if (_rwId != null) 'rw_id': '$_rwId',
      if (_rtId != null) 'rt_id': '$_rtId',
      'alamat': _alamat.text.trim(),
      'domisili_luar': _domisiliLuar ? '1' : '0',
      'punya_ktp': _punyaKtp ? '1' : '0',
      'punya_kk': _punyaKk ? '1' : '0',
      'nama_ayah': _namaAyah.text.trim(),
      'nama_ibu': _namaIbu.text.trim(),
      'telepon': _telepon.text.trim(),
      for (final (kolomKategori, _, _) in _kolomKategori)
        if (_kategori[kolomKategori] != null)
          kolomKategori: '${_kategori[kolomKategori]}',
      if (_ubah) 'versi': '${widget.awal!.versi}',
      if (_ubah && _hapusFoto) 'hapus_foto': '1',
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahPenduduk(
          widget.awal!.id,
          kolom,
          fotoPath: _fotoBaruPath,
        );
      } else {
        await widget.keadaan.api.tambahPenduduk(kolom, fotoPath: _fotoBaruPath);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Data penduduk diperbarui.' : 'Penduduk ditambahkan.',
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

  Widget _kolomTeks(
    TextEditingController kontrol,
    String label, {
    String kolom = '',
    bool wajib = false,
    bool hanyaBaca = false,
    TextInputType? papanKetik,
    int? maksHuruf,
    String? petunjuk,
  }) {
    return TextFormField(
      controller: kontrol,
      readOnly: hanyaBaca,
      keyboardType: papanKetik,
      maxLength: maksHuruf,
      decoration: InputDecoration(
        labelText: label,
        hintText: petunjuk,
        errorText: kolom.isEmpty ? null : _galat(kolom),
        counterText: maksHuruf == null ? null : '',
      ),
      validator: wajib
          ? (v) =>
                (v == null || v.trim().isEmpty) ? '$label wajib diisi.' : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final fotoLama = widget.awal?.fotoUrl;
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah penduduk' : 'Tambah penduduk')),
      body: _memuatPilihan
          ? const KeadaanMemuat(pesan: 'Memuat pilihan formulir…')
          : Form(
              key: _kunciForm,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // Foto
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundColor: tema.colorScheme.primary.withValues(
                            alpha: 0.12,
                          ),
                          backgroundImage: _fotoBaruPath != null
                              ? FileImage(File(_fotoBaruPath!))
                              : (!_hapusFoto && fotoLama != null
                                    ? NetworkImage(
                                        fotoLama,
                                        headers: {
                                          if (widget.keadaan.api.token != null)
                                            'Authorization':
                                                'Bearer ${widget.keadaan.api.token}',
                                        },
                                      )
                                    : null),
                          child:
                              (_fotoBaruPath == null &&
                                  (_hapusFoto || fotoLama == null))
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 52,
                                  color: tema.colorScheme.primary,
                                )
                              : null,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _pilihFoto(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_rounded),
                              label: const Text('Kamera'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _pilihFoto(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text('Galeri'),
                            ),
                            if (_fotoBaruPath != null ||
                                (!_hapusFoto && fotoLama != null))
                              TextButton.icon(
                                onPressed: () => setState(() {
                                  _fotoBaruPath = null;
                                  _hapusFoto = true;
                                }),
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Hapus foto'),
                              ),
                          ],
                        ),
                        if (_galat('foto') != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _galat('foto')!,
                              style: TextStyle(color: tema.colorScheme.error),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const JudulKelompok('Identitas'),
                  if (_ubah)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Nama, NIK, jenis kelamin, dan tempat/tanggal lahir '
                        'adalah data penting: ubah lewat peristiwa perubahan '
                        'data di halaman detail.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  _kolomTeks(
                    _nik,
                    'NIK',
                    kolom: 'nik',
                    wajib: true,
                    hanyaBaca: _ubah,
                    maksHuruf: 16,
                    papanKetik: TextInputType.number,
                  ),
                  const SizedBox(height: 14),
                  _kolomTeks(
                    _nama,
                    'Nama lengkap',
                    kolom: 'nama',
                    wajib: true,
                    hanyaBaca: _ubah,
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'L', label: Text('Laki-laki')),
                      ButtonSegment(value: 'P', label: Text('Perempuan')),
                    ],
                    selected: {?_jenisKelamin},
                    emptySelectionAllowed: true,
                    onSelectionChanged: _ubah
                        ? null
                        : (s) => setState(() => _jenisKelamin = s.firstOrNull),
                  ),
                  if (_galat('jenis_kelamin') != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _galat('jenis_kelamin')!,
                        style: TextStyle(color: tema.colorScheme.error),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _kolomTeks(
                    _tempatLahir,
                    'Tempat lahir',
                    kolom: 'tempat_lahir',
                    wajib: true,
                    hanyaBaca: _ubah,
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: _ubah ? null : _pilihTanggal,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Tanggal lahir',
                        errorText: _galat('tanggal_lahir'),
                        suffixIcon: const Icon(Icons.calendar_month_rounded),
                      ),
                      child: Text(
                        _tanggalLahir == null
                            ? 'Pilih tanggal'
                            : tanggalTampil(_isoTanggal(_tanggalLahir!)),
                      ),
                    ),
                  ),
                  const JudulKelompok('Keluarga & wilayah'),
                  if (_keluarga != null)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.family_restroom_rounded),
                        title: Text(_keluarga!.label),
                        subtitle: Text(
                          [
                            if (_keluarga!.alamat != null) _keluarga!.alamat!,
                            if (_keluarga!.dusun != null) _keluarga!.dusun!,
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Lepas dari keluarga',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _keluarga = null),
                        ),
                      ),
                    )
                  else ...[
                    TextField(
                      controller: _cariKeluarga,
                      onChanged: _cariKeluargaBerubah,
                      decoration: InputDecoration(
                        labelText: 'Keluarga (KK)',
                        hintText: 'Cari nama kepala, alamat, atau nomor KK…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _mencariKeluarga
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                        errorText: _galat('keluarga_id'),
                      ),
                    ),
                    for (final k in _hasilKeluarga)
                      ListTile(
                        leading: const Icon(Icons.family_restroom_rounded),
                        title: Text(k.label),
                        subtitle: Text(
                          [
                            if (k.alamat != null) k.alamat!,
                            if (k.dusun != null) k.dusun!,
                          ].join(' · '),
                        ),
                        onTap: () => _pilihKeluarga(k),
                      ),
                  ],
                  const SizedBox(height: 14),
                  PemilihWilayah(
                    pohon: _pohon,
                    dusunId: _dusunId,
                    rwId: _rwId,
                    rtId: _rtId,
                    galatDusun: _galat('dusun_id'),
                    galatRw: _galat('rw_id'),
                    galatRt: _galat('rt_id'),
                    onChanged: (d, r, t) => setState(() {
                      _dusunId = d;
                      _rwId = r;
                      _rtId = t;
                    }),
                  ),
                  const SizedBox(height: 14),
                  _kolomTeks(_alamat, 'Alamat', kolom: 'alamat'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Domisili di luar desa'),
                    value: _domisiliLuar,
                    onChanged: (v) => setState(() => _domisiliLuar = v),
                  ),
                  const JudulKelompok('Kategori'),
                  for (final (kolom, label, wajib) in _kolomKategori) ...[
                    PilihanDropdown(
                      label: label,
                      wajib: wajib,
                      nilai: _kategori[kolom],
                      galat: _galat(kolom),
                      pilihan:
                          _pilihanKategori[kolom.replaceAll('_id', '')] ??
                          const [],
                      onChanged: (id) => setState(() => _kategori[kolom] = id),
                    ),
                    const SizedBox(height: 14),
                  ],
                  const JudulKelompok('Lainnya'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Punya KTP'),
                    value: _punyaKtp,
                    onChanged: (v) => setState(() => _punyaKtp = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Punya KK'),
                    value: _punyaKk,
                    onChanged: (v) => setState(() => _punyaKk = v),
                  ),
                  const SizedBox(height: 8),
                  _kolomTeks(_namaAyah, 'Nama ayah', kolom: 'nama_ayah'),
                  const SizedBox(height: 14),
                  _kolomTeks(_namaIbu, 'Nama ibu', kolom: 'nama_ibu'),
                  const SizedBox(height: 14),
                  _kolomTeks(
                    _telepon,
                    'Nomor telepon',
                    kolom: 'telepon',
                    papanKetik: TextInputType.phone,
                  ),
                  if (_galat('versi') != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _galat('versi')!,
                      style: TextStyle(color: tema.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 28),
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
                          : (_ubah ? 'Simpan perubahan' : 'Tambah penduduk'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
