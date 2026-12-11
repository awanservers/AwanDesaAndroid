import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_surat.dart';
import '../keadaan.dart';
import '../model_kependudukan.dart';
import '../model_surat.dart';
import 'bersama.dart';
import 'lembar_surat.dart';

const _kolomManual = <(String, String)>[
  ('nama', 'Nama lengkap'),
  ('nik', 'NIK (opsional)'),
  ('tempat_lahir', 'Tempat lahir (opsional)'),
  ('tanggal_lahir', 'Tanggal lahir (opsional)'),
  ('agama', 'Agama (opsional)'),
  ('pekerjaan', 'Pekerjaan (opsional)'),
  ('status_perkawinan', 'Status perkawinan (opsional)'),
  ('alamat', 'Alamat (opsional)'),
  ('dusun', 'Dusun (opsional)'),
  ('rw', 'RW (opsional)'),
  ('rt', 'RT (opsional)'),
];

String _iso(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// Buat surat: jenis + field dinamis, sumber warga tercatat
/// (autocomplete tersamar) atau manual belum tercatat,
/// keperluan, penandatangan layak, pratinjau, terbitkan.
class LayarBuatSurat extends StatefulWidget {
  const LayarBuatSurat({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarBuatSurat> createState() => _LayarBuatSuratState();
}

class _LayarBuatSuratState extends State<LayarBuatSurat> {
  FormulirSurat? _formulir;
  String? _galatMuat;
  int? _jenisId;
  String _sumber = 'tercatat'; // tercatat | manual
  CalonWargaSurat? _warga;
  final _kontrolCari = TextEditingController();
  List<CalonWargaSurat> _hasilCari = const [];
  bool _mencari = false;
  Timer? _tunda;
  final _manual = {
    for (final (kunci, _) in _kolomManual) kunci: TextEditingController(),
  };
  String? _jenisKelaminManual;
  final _keperluan = TextEditingController();
  final _isian = <String, TextEditingController>{};
  String _penandatangan = 'kepala';
  int? _pltId;
  Map<String, List<String>> _galatServer = const {};
  bool _sibuk = false;

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  JenisSuratPilihan? get _jenis =>
      _formulir?.jenis.where((j) => j.id == _jenisId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _kontrolCari.dispose();
    _keperluan.dispose();
    for (final k in _manual.values) {
      k.dispose();
    }
    for (final k in _isian.values) {
      k.dispose();
    }
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _galatMuat = null);
    try {
      final formulir = await widget.keadaan.api.formulirSurat();
      if (!mounted) return;
      setState(() {
        _formulir = formulir;
        _jenisId = formulir.jenis.firstOrNull?.id;
        // Tanpa izin lihat penduduk, sumber tercatat ditolak
        // server; langsung arahkan ke isian manual.
        if (!formulir.bolehLihatPenduduk) _sumber = 'manual';
        if (formulir.kepalaNama == null && formulir.sekdesNama != null) {
          _penandatangan = 'an_sekdes';
        }
        _siapkanIsian();
      });
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
        return;
      }
      if (mounted) setState(() => _galatMuat = e.pesan);
    }
  }

  void _siapkanIsian() {
    for (final field in _jenis?.fieldTambahan ?? const <FieldSurat>[]) {
      _isian.putIfAbsent(field.kunci, TextEditingController.new);
    }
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
        final hasil = await widget.keadaan.api.cariPendudukSurat(q.trim());
        if (mounted) {
          setState(() {
            _hasilCari = hasil;
            _mencari = false;
          });
        }
      } on GalatApi catch (e) {
        if (mounted) {
          setState(() => _mencari = false);
          await tanganiGalat(context, widget.keadaan, e);
        }
      }
    });
  }

  Map<String, dynamic> _body() {
    final jenis = _jenis!;
    return {
      'jenis_surat_id': jenis.id,
      'sumber': _sumber,
      if (_sumber == 'tercatat') 'penduduk_id': _warga?.id,
      if (_sumber == 'manual')
        'isian_manual': {
          for (final (kunci, _) in _kolomManual)
            if (_manual[kunci]!.text.trim().isNotEmpty)
              kunci: _manual[kunci]!.text.trim(),
          if (_jenisKelaminManual != null) 'jenis_kelamin': _jenisKelaminManual,
        },
      'keperluan': _keperluan.text.trim(),
      'isian_tambahan': {
        for (final field in jenis.fieldTambahan)
          if ((_isian[field.kunci]?.text.trim() ?? '').isNotEmpty)
            field.kunci: _isian[field.kunci]!.text.trim(),
      },
      'penandatangan': _penandatangan,
      if (_penandatangan == 'plt') 'penandatangan_id': _pltId,
    };
  }

  String? _cekLokal() {
    if (_jenis == null) return 'Jenis surat wajib dipilih.';
    if (_sumber == 'tercatat' && _warga == null) {
      return 'Pilih penduduk yang akan dibuatkan surat.';
    }
    if (_sumber == 'manual' && _manual['nama']!.text.trim().isEmpty) {
      return 'Nama pada isian manual wajib diisi.';
    }
    if (_keperluan.text.trim().isEmpty) return 'Keperluan surat wajib diisi.';
    for (final field in _jenis!.fieldTambahan) {
      if (field.wajib && (_isian[field.kunci]?.text.trim() ?? '').isEmpty) {
        return '${field.label} wajib diisi.';
      }
    }
    if (_penandatangan == 'plt' && _pltId == null) {
      return 'Pilih perangkat desa aktif sebagai Plt. Kepala Desa.';
    }
    return null;
  }

  Future<void> _pratinjau() async {
    final cek = _cekLokal();
    if (cek != null) {
      tampilPesan(context, cek);
      return;
    }
    setState(() {
      _sibuk = true;
      _galatServer = const {};
    });
    try {
      final body = _body();
      final pratinjau = await widget.keadaan.api.pratinjauSurat(body);
      if (!mounted) return;
      final terbit = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => LayarPratinjauSurat(
            keadaan: widget.keadaan,
            body: body,
            pratinjau: pratinjau,
          ),
        ),
      );
      if (terbit == true && mounted) Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() => _galatServer = e.errors ?? const {});
      if (e.errors == null) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _pilihTanggal(
    TextEditingController kontrol,
    String label,
  ) async {
    final awal = DateTime.tryParse(kontrol.text.trim());
    final dipilih = await showDatePicker(
      context: context,
      initialDate: awal ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(DateTime.now().year + 5),
      helpText: label,
    );
    if (dipilih != null) setState(() => kontrol.text = _iso(dipilih));
  }

  Future<void> _pilihJam(TextEditingController kontrol, String label) async {
    final bagian = kontrol.text.trim().split(':');
    final awal = bagian.length == 2
        ? TimeOfDay(
            hour: int.tryParse(bagian[0]) ?? 8,
            minute: int.tryParse(bagian[1]) ?? 0,
          )
        : const TimeOfDay(hour: 8, minute: 0);
    final dipilih = await showTimePicker(
      context: context,
      initialTime: awal,
      helpText: label,
    );
    if (dipilih != null) {
      setState(
        () => kontrol.text =
            '${dipilih.hour.toString().padLeft(2, '0')}:'
            '${dipilih.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  Widget _kolomField(FieldSurat field) {
    final kontrol = _isian[field.kunci]!;
    final label = field.wajib ? field.label : '${field.label} (opsional)';
    final galat = _galat('isian_tambahan.${field.kunci}');
    switch (field.tipe) {
      case 'tanggal':
        return InkWell(
          onTap: () => _pilihTanggal(kontrol, field.label),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              errorText: galat,
              suffixIcon: const Icon(Icons.calendar_month_rounded),
            ),
            child: Text(
              kontrol.text.isEmpty
                  ? 'Pilih tanggal'
                  : tanggalTampil(kontrol.text),
            ),
          ),
        );
      case 'jam':
        return InkWell(
          onTap: () => _pilihJam(kontrol, field.label),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              errorText: galat,
              suffixIcon: const Icon(Icons.schedule_rounded),
            ),
            child: Text(kontrol.text.isEmpty ? 'Pilih jam' : kontrol.text),
          ),
        );
      case 'angka':
        return TextField(
          controller: kontrol,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: InputDecoration(labelText: label, errorText: galat),
        );
      default:
        return TextField(
          controller: kontrol,
          decoration: InputDecoration(labelText: label, errorText: galat),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formulir = _formulir;
    return Scaffold(
      appBar: AppBar(title: const Text('Buat surat')),
      body: _galatMuat != null
          ? KeadaanGagal(pesan: _galatMuat!, cobaLagi: _muat)
          : formulir == null
          ? const KeadaanMemuat(pesan: 'Memuat formulir surat…')
          : _isiFormulir(formulir),
    );
  }

  Widget _isiFormulir(FormulirSurat formulir) {
    final tema = Theme.of(context);
    final jenis = _jenis;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (formulir.tanggalLabel != null)
          Text(
            'Tanggal surat: ${formulir.tanggalLabel}'
            '${formulir.polaNomor == null ? '' : ' · Pola nomor ${formulir.polaNomor}'}',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        const JudulKelompok('Jenis surat'),
        PilihanDropdown(
          label: 'Jenis surat',
          nilai: _jenisId,
          galat: _galat('jenis_surat_id'),
          pilihan: formulir.jenis.map((j) => Pilihan(j.id, j.nama)).toList(),
          onChanged: (id) => setState(() {
            _jenisId = id;
            _siapkanIsian();
          }),
        ),
        if (jenis?.kodeKlasifikasi != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Kode klasifikasi ${jenis!.kodeKlasifikasi}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const JudulKelompok('Warga yang dibuatkan surat'),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'tercatat',
              icon: Icon(Icons.person_search_rounded),
              label: Text('Tercatat'),
            ),
            ButtonSegment(
              value: 'manual',
              icon: Icon(Icons.edit_note_rounded),
              label: Text('Belum tercatat'),
            ),
          ],
          selected: {_sumber},
          onSelectionChanged: (pilihan) =>
              setState(() => _sumber = pilihan.first),
        ),
        const SizedBox(height: 14),
        if (_sumber == 'tercatat') ...[
          if (!formulir.bolehLihatPenduduk)
            Text(
              'Akun Anda tidak punya izin lihat penduduk, jadi surat '
              'dari data tercatat tidak bisa dibuat. Gunakan isian '
              'manual atau minta admin memberikan izin tersebut.',
              style: TextStyle(color: tema.colorScheme.error),
            )
          else if (_warga != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_rounded),
                title: Text(
                  _warga!.nama,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    'NIK ${_warga!.nikMasked ?? '-'}',
                    if (_warga!.statusAktif != 'aktif')
                      statusAktifLabel(_warga!.statusAktif),
                  ].join(' · '),
                ),
                trailing: IconButton(
                  tooltip: 'Ganti warga',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _warga = null),
                ),
              ),
            )
          else ...[
            TextField(
              controller: _kontrolCari,
              onChanged: _cariBerubah,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cari nama atau NIK lengkap',
                hintText: 'Ketik minimal 2 huruf…',
                prefixIcon: const Icon(Icons.search_rounded),
                errorText: _galat('penduduk_id'),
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
              ),
            ),
            if (_hasilCari.isNotEmpty)
              Card(
                margin: const EdgeInsets.only(top: 10),
                child: Column(
                  children: [
                    for (final calon in _hasilCari)
                      ListTile(
                        title: Text(calon.nama),
                        subtitle: Text(
                          [
                            'NIK ${calon.nikMasked ?? '-'}',
                            if (calon.statusAktif != 'aktif')
                              statusAktifLabel(calon.statusAktif),
                          ].join(' · '),
                        ),
                        onTap: () => setState(() {
                          _warga = calon;
                          _hasilCari = const [];
                        }),
                      ),
                  ],
                ),
              )
            else if (_kontrolCari.text.trim().length >= 2 && !_mencari)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Tidak ada penduduk yang cocok. NIK hanya ketemu '
                  'bila ditulis lengkap 16 digit.',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ] else ...[
          for (final (kunci, label) in _kolomManual) ...[
            if (kunci == 'tanggal_lahir')
              InkWell(
                onTap: () => _pilihTanggal(_manual[kunci]!, 'Tanggal lahir'),
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: label,
                    errorText: _galat('isian_manual.$kunci'),
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(
                    _manual[kunci]!.text.isEmpty
                        ? 'Pilih tanggal'
                        : tanggalTampil(_manual[kunci]!.text),
                  ),
                ),
              )
            else
              TextField(
                controller: _manual[kunci],
                keyboardType: kunci == 'nik'
                    ? TextInputType.number
                    : TextInputType.text,
                inputFormatters: kunci == 'nik'
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                maxLength: kunci == 'nik' ? 16 : null,
                decoration: InputDecoration(
                  labelText: label,
                  errorText: _galat('isian_manual.$kunci'),
                  counterText: kunci == 'nik' ? '' : null,
                  helperText: kunci == 'nik' ? '16 digit bila ada.' : null,
                ),
              ),
            const SizedBox(height: 14),
          ],
          PilihanDropdown(
            label: 'Jenis kelamin (opsional)',
            wajib: false,
            nilai: switch (_jenisKelaminManual) {
              'L' => 1,
              'P' => 2,
              _ => null,
            },
            galat: _galat('isian_manual.jenis_kelamin'),
            pilihan: const [Pilihan(1, 'Laki-laki'), Pilihan(2, 'Perempuan')],
            onChanged: (id) => setState(
              () => _jenisKelaminManual = switch (id) {
                1 => 'L',
                2 => 'P',
                _ => null,
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Surat dari isian manual ditandai sebagai sumber manual '
            'di arsip dan redaksinya menyatakan belum tercatat.',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (_galat('isian_manual') != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _galat('isian_manual')!,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ),
        if (jenis != null && jenis.fieldTambahan.isNotEmpty) ...[
          const JudulKelompok('Isian jenis surat'),
          for (final field in jenis.fieldTambahan) ...[
            _kolomField(field),
            const SizedBox(height: 14),
          ],
          if (_galat('isian_tambahan') != null)
            Text(
              _galat('isian_tambahan')!,
              style: TextStyle(color: tema.colorScheme.error),
            ),
        ],
        const JudulKelompok('Keperluan'),
        TextField(
          controller: _keperluan,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Keperluan surat',
            hintText: 'Mis. mengurus KTP, melamar pekerjaan…',
            errorText: _galat('keperluan'),
          ),
        ),
        const JudulKelompok('Penandatangan'),
        RadioGroup<String>(
          groupValue: _penandatangan,
          onChanged: (nilai) =>
              setState(() => _penandatangan = nilai ?? 'kepala'),
          child: Column(
            children: [
              RadioListTile<String>(
                value: 'kepala',
                enabled: formulir.kepalaNama != null,
                title: const Text('Kepala Desa'),
                subtitle: Text(
                  formulir.kepalaNama ??
                      (formulir.kepalaMasaLewat
                          ? 'Masa jabatan kepala desa sudah lewat'
                                '${formulir.kepalaSelesai == null ? '' : ' (${tanggalTampil(formulir.kepalaSelesai)})'}; '
                                'pilih a.n. atau Plt.'
                          : 'Nama kepala desa belum diisi'),
                ),
              ),
              RadioListTile<String>(
                value: 'an_sekdes',
                enabled: formulir.sekdesNama != null,
                title: const Text('a.n. Kepala Desa (Sekretaris Desa)'),
                subtitle: Text(
                  formulir.sekdesNama ??
                      (formulir.sekdesMasaLewat
                          ? 'Masa jabatan sekretaris desa sudah lewat'
                                '${formulir.sekdesSelesai == null ? '' : ' (${tanggalTampil(formulir.sekdesSelesai)})'}'
                          : 'Sekretaris desa belum tercatat'),
                ),
              ),
              const RadioListTile<String>(
                value: 'plt',
                title: Text('Plt. Kepala Desa'),
                subtitle: Text('Perangkat desa yang masih menjabat'),
              ),
            ],
          ),
        ),
        if (_penandatangan == 'plt') ...[
          const SizedBox(height: 6),
          PilihanDropdown(
            label: 'Perangkat Plt.',
            nilai: _pltId,
            galat: _galat('penandatangan_id'),
            pilihan: formulir.perangkat
                .map(
                  (p) => Pilihan(
                    p.id,
                    p.jabatan == null ? p.nama : '${p.nama} — ${p.jabatan}',
                  ),
                )
                .toList(),
            onChanged: (id) => setState(() => _pltId = id),
          ),
        ],
        if (_galat('penandatangan') != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _galat('penandatangan')!,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: _sibuk ? null : _pratinjau,
          icon: const Icon(Icons.visibility_rounded),
          label: Text(_sibuk ? 'Menyiapkan pratinjau…' : 'Pratinjau surat'),
        ),
      ],
    );
  }
}

/// Pratinjau lembar surat sebelum terbit; nomor belum ada.
/// Terbitkan → nomor beku tampil + tawaran cetak PDF.
class LayarPratinjauSurat extends StatefulWidget {
  const LayarPratinjauSurat({
    super.key,
    required this.keadaan,
    required this.body,
    required this.pratinjau,
  });

  final KeadaanApp keadaan;
  final Map<String, dynamic> body;
  final PratinjauSurat pratinjau;

  @override
  State<LayarPratinjauSurat> createState() => _LayarPratinjauSuratState();
}

class _LayarPratinjauSuratState extends State<LayarPratinjauSurat> {
  bool _sibuk = false;
  SuratTerbit? _terbit;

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

  Future<void> _terbitkan() async {
    setState(() => _sibuk = true);
    try {
      final terbit = await widget.keadaan.api.terbitkanSurat(widget.body);
      if (!mounted) return;
      setState(() => _terbit = terbit);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _cetak() async {
    final terbit = _terbit;
    if (terbit == null) return;
    final kertas = await dialogPilihKertas(context);
    if (kertas == null || !mounted) return;
    setState(() => _sibuk = true);
    try {
      final berkas = await widget.keadaan.api.cetakSurat(
        terbit.id,
        kertas: kertas,
      );
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final p = widget.pratinjau;
    final terbit = _terbit;
    return PopScope(
      canPop: _bolehKembali,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali(terbit != null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(terbit == null ? 'Pratinjau surat' : 'Surat terbit'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (terbit != null) ...[
              Card(
                color: tema.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 44,
                        color: tema.colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${terbit.jenisNama ?? 'Surat'} berhasil diterbitkan',
                        textAlign: TextAlign.center,
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nomor ${terbit.nomorLengkap ?? '-'}',
                        textAlign: TextAlign.center,
                        style: tema.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (terbit.namaWarga != null)
                        Text(
                          'untuk ${terbit.namaWarga}'
                          '${terbit.tanggalLabel == null ? '' : ' · ${terbit.tanggalLabel}'}',
                          textAlign: TextAlign.center,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'Periksa isi surat. Nomor ditentukan server saat '
                  'diterbitkan dan tidak bisa diubah sesudahnya.',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            LembarSurat(
              kop: p.kop,
              jenisNama: terbit?.jenisNama ?? p.jenisNama,
              nomorLengkap: terbit?.nomorLengkap,
              tanggalLabel: terbit?.tanggalLabel ?? p.tanggalLabel,
              isiHtml: p.isiHtml,
              penandatangan: p.penandatangan,
            ),
            const SizedBox(height: 20),
            if (terbit == null) ...[
              FilledButton.icon(
                onPressed: _sibuk ? null : _terbitkan,
                icon: const Icon(Icons.send_rounded),
                label: Text(_sibuk ? 'Menerbitkan…' : 'Terbitkan surat'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _sibuk ? null : () => _kembali(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Kembali ubah isian'),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: _sibuk ? null : _cetak,
                icon: const Icon(Icons.print_rounded),
                label: Text(_sibuk ? 'Menyiapkan PDF…' : 'Cetak PDF'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _sibuk ? null : () => _kembali(true),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
