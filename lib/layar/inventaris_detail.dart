import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_layanan.dart';
import '../keadaan.dart';
import '../model_layanan.dart';
import 'bersama.dart';
import 'inventaris_formulir.dart';

/// Detail aset: foto, data (nilai tidak dibesarkan/ditebalkan),
/// riwayat peminjaman, pinjam/kembali, label QR satu aset,
/// hapuskan/pulihkan, hapus permanen 🔒. Tombol sesuai izin.
class LayarDetailAset extends StatefulWidget {
  const LayarDetailAset({
    super.key,
    required this.keadaan,
    required this.asetId,
  });

  final KeadaanApp keadaan;
  final int asetId;

  @override
  State<LayarDetailAset> createState() => _LayarDetailAsetState();
}

class _LayarDetailAsetState extends State<LayarDetailAset> {
  DetailAset? _detail;
  bool _memuat = true;
  bool _sibuk = false;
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

  String? _galat;

  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('inventaris.ubah');
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('inventaris.hapus');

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
      final d = await widget.keadaan.api.detailAset(widget.asetId);
      if (!mounted) return;
      setState(() {
        _detail = d;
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

  /// Terapkan balasan aksi tulis; balasan tanpa izin lihat
  /// tidak membawa detail, jadi muat ulang detailnya.
  Future<void> _terapkan(DetailAset hasil, String pesan) async {
    _berubah = true;
    if (hasil.peminjaman.isEmpty && hasil.nilaiPerolehan == null) {
      await _muat();
    } else if (mounted) {
      setState(() => _detail = hasil);
    }
    if (mounted) tampilPesan(context, pesan);
  }

  Future<void> _jalankan(
    Future<DetailAset> Function() aksi,
    String pesan,
  ) async {
    setState(() => _sibuk = true);
    try {
      final hasil = await aksi();
      if (mounted) await _terapkan(hasil, pesan);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  Future<void> _ubah() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LayarFormulirAset(keadaan: widget.keadaan, awal: _detail),
      ),
    );
    if (berubah == true) {
      _berubah = true;
      await _muat();
    }
  }

  Future<void> _label() async {
    setState(() => _sibuk = true);
    try {
      final berkas = await widget.keadaan.api.labelAset(
        widget.asetId,
        _detail!.kode,
      );
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _pinjamkan() async {
    final d = _detail!;
    final satuan = asetSatuan(d.kategori, d.pencatatan);
    final nama = TextEditingController();
    final hp = TextEditingController();
    final jumlah = TextEditingController(text: '1');
    final keperluan = TextEditingController();
    var tanggalPinjam = DateTime.now();
    var tanggalRencana = DateTime.now().add(const Duration(days: 7));
    var galatServer = const <String, List<String>>{};
    var sibuk = false;

    final selesai = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          Future<void> pilihTanggal(bool rencana) async {
            final dipilih = await showDatePicker(
              context: context,
              initialDate: rencana ? tanggalRencana : tanggalPinjam,
              firstDate: DateTime(2000),
              lastDate: DateTime(DateTime.now().year + 5),
              helpText: rencana ? 'Rencana kembali' : 'Tanggal pinjam',
            );
            if (dipilih != null) {
              setState(() {
                if (rencana) {
                  tanggalRencana = dipilih;
                } else {
                  tanggalPinjam = dipilih;
                }
              });
            }
          }

          Widget kolomTanggal(String label, DateTime nilai, bool rencana) =>
              InkWell(
                onTap: () => pilihTanggal(rencana),
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: label,
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                    errorText:
                        galatServer[rencana
                                ? 'tanggal_rencana_kembali'
                                : 'tanggal_pinjam']
                            ?.firstOrNull,
                  ),
                  child: Text(tanggalTampil(_iso(nilai))),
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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pinjamkan ${d.nama}',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tersedia ${d.jumlahTersedia} dari ${d.jumlah} '
                      '${d.satuan ?? 'unit'}.',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nama,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: 'Nama peminjam',
                        errorText: galatServer['nama_peminjam']?.firstOrNull,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: hp,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Nomor HP (boleh kosong)',
                        errorText: galatServer['nomor_hp']?.firstOrNull,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: jumlah,
                      enabled: !satuan,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Jumlah dipinjam (${d.satuan ?? 'unit'})',
                        helperText: satuan
                            ? 'Aset satuan hanya dapat dipinjam 1 unit.'
                            : null,
                        errorText: galatServer['jumlah']?.firstOrNull,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: kolomTanggal(
                            'Tanggal pinjam',
                            tanggalPinjam,
                            false,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: kolomTanggal(
                            'Rencana kembali',
                            tanggalRencana,
                            true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: keperluan,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Keperluan',
                        errorText: galatServer['keperluan']?.firstOrNull,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: sibuk
                          ? null
                          : () async {
                              setState(() {
                                sibuk = true;
                                galatServer = const {};
                              });
                              try {
                                final hasil = await widget.keadaan.api
                                    .pinjamkanAset(widget.asetId, {
                                      'nama_peminjam': nama.text.trim(),
                                      'nomor_hp': hp.text.trim().isEmpty
                                          ? null
                                          : hp.text.trim(),
                                      'jumlah':
                                          int.tryParse(jumlah.text.trim()) ?? 0,
                                      'tanggal_pinjam': _iso(tanggalPinjam),
                                      'tanggal_rencana_kembali': _iso(
                                        tanggalRencana,
                                      ),
                                      'keperluan': keperluan.text.trim(),
                                    });
                                if (context.mounted) {
                                  Navigator.pop(context, true);
                                }
                                if (mounted) {
                                  await _terapkan(
                                    hasil,
                                    'Aset dipinjamkan ke ${nama.text.trim()}.',
                                  );
                                }
                              } on GalatApi catch (e) {
                                setState(() {
                                  sibuk = false;
                                  galatServer = e.errors ?? const {};
                                });
                                if (e.errors == null && context.mounted) {
                                  tampilPesan(context, e.pesan);
                                }
                              }
                            },
                      icon: const Icon(Icons.output_rounded),
                      label: Text(sibuk ? 'Menyimpan…' : 'Pinjamkan'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (selesai == true) _berubah = true;
  }

  Future<void> _kembalikan(Peminjaman p) async {
    var tanggal = DateTime.now();
    var kondisi = _detail!.kondisi ?? 'baik';
    final catatan = TextEditingController();
    var galatServer = const <String, List<String>>{};
    var sibuk = false;

    final selesai = await showModalBottomSheet<bool>(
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
                Text(
                  'Kembalikan dari ${p.namaPeminjam}',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final dipilih = await showDatePicker(
                      context: context,
                      initialDate: tanggal,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                      helpText: 'Tanggal kembali',
                    );
                    if (dipilih != null) setState(() => tanggal = dipilih);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Tanggal kembali',
                      suffixIcon: const Icon(Icons.calendar_month_rounded),
                      errorText: galatServer['tanggal_kembali']?.firstOrNull,
                    ),
                    child: Text(tanggalTampil(_iso(tanggal))),
                  ),
                ),
                const SizedBox(height: 14),
                PilihanTeksDropdown(
                  label: 'Kondisi saat kembali',
                  nilai: kondisi,
                  pilihan: _detail!.kondisiPilihan.isEmpty
                      ? kondisiAset
                      : _detail!.kondisiPilihan,
                  galat: galatServer['kondisi_kembali']?.firstOrNull,
                  onChanged: (v) => setState(() => kondisi = v ?? 'baik'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: catatan,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Catatan kembali (boleh kosong)',
                    errorText: galatServer['catatan_kembali']?.firstOrNull,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: sibuk
                      ? null
                      : () async {
                          setState(() {
                            sibuk = true;
                            galatServer = const {};
                          });
                          try {
                            final hasil = await widget.keadaan.api
                                .kembalikanAset(widget.asetId, p.id, {
                                  'tanggal_kembali': _iso(tanggal),
                                  'kondisi_kembali': kondisi,
                                  'catatan_kembali': catatan.text.trim().isEmpty
                                      ? null
                                      : catatan.text.trim(),
                                });
                            if (context.mounted) Navigator.pop(context, true);
                            if (mounted) {
                              await _terapkan(
                                hasil,
                                'Pengembalian berhasil dicatat.',
                              );
                            }
                          } on GalatApi catch (e) {
                            setState(() {
                              sibuk = false;
                              galatServer = e.errors ?? const {};
                            });
                            if (e.errors == null && context.mounted) {
                              tampilPesan(context, e.pesan);
                            }
                          }
                        },
                  icon: const Icon(Icons.assignment_return_rounded),
                  label: Text(sibuk ? 'Menyimpan…' : 'Catat kembali'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selesai == true) _berubah = true;
  }

  Future<void> _hapuskan() async {
    final alasan = TextEditingController();
    var tanggal = DateTime.now();
    var galatServer = const <String, List<String>>{};
    var sibuk = false;
    final selesai = await showModalBottomSheet<bool>(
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
                Text(
                  'Hapuskan aset ini?',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aset keluar dari daftar aktif tetapi catatannya tetap '
                  'tersimpan dan bisa dipulihkan.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: alasan,
                  autofocus: true,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Alasan penghapusan',
                    errorText: galatServer['alasan_penghapusan']?.firstOrNull,
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final dipilih = await showDatePicker(
                      context: context,
                      initialDate: tanggal,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                      helpText: 'Tanggal penghapusan',
                    );
                    if (dipilih != null) setState(() => tanggal = dipilih);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Tanggal penghapusan',
                      suffixIcon: const Icon(Icons.calendar_month_rounded),
                      errorText:
                          galatServer['tanggal_penghapusan']?.firstOrNull,
                    ),
                    child: Text(tanggalTampil(_iso(tanggal))),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: sibuk
                      ? null
                      : () async {
                          setState(() {
                            sibuk = true;
                            galatServer = const {};
                          });
                          try {
                            final hasil = await widget.keadaan.api.hapuskanAset(
                              widget.asetId,
                              alasan: alasan.text.trim(),
                              tanggal: _iso(tanggal),
                            );
                            if (context.mounted) Navigator.pop(context, true);
                            if (mounted) {
                              await _terapkan(
                                hasil,
                                'Aset dihapuskan dari daftar aktif.',
                              );
                            }
                          } on GalatApi catch (e) {
                            setState(() {
                              sibuk = false;
                              galatServer = e.errors ?? const {};
                            });
                            if (e.errors == null && context.mounted) {
                              tampilPesan(context, e.pesan);
                            }
                          }
                        },
                  child: Text(sibuk ? 'Menyimpan…' : 'Hapuskan aset'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selesai == true) _berubah = true;
  }

  Future<void> _hapusPermanen() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.delete_forever_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: const Text('Hapus permanen aset ini?'),
        content: const Text(
          'Catatan aset dan fotonya dihapus selamanya dan tercatat di '
          'log aktivitas. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus permanen'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    setState(() => _sibuk = true);
    try {
      // 🔒 Server menjawab 428 bila konfirmasi sandi belum dibuka.
      final hasil = await denganKonfirmasiSandi<bool>(
        context,
        widget.keadaan,
        () async {
          await widget.keadaan.api.hapusPermanenAset(widget.asetId);
          return true;
        },
      );
      if (!mounted) return;
      if (hasil == true) {
        tampilPesan(context, 'Aset berhasil dihapus permanen.');
        _kembali(true);
      }
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  /// Baris label–nilai biasa; nilai aset tidak ditebalkan.
  Widget _baris(ThemeData tema, String label, String? nilai) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            (nilai == null || nilai.isEmpty) ? '-' : nilai,
            style: tema.textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );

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
          title: const Text('Detail aset'),
          actions: [
            if (d != null)
              IconButton(
                tooltip: 'Cetak label QR',
                onPressed: _sibuk ? null : _label,
                icon: const Icon(Icons.qr_code_2_rounded),
              ),
            if (_bolehUbah && d != null)
              IconButton(
                tooltip: 'Ubah aset',
                onPressed: _sibuk ? null : _ubah,
                icon: const Icon(Icons.edit_rounded),
              ),
          ],
        ),
        body: _memuat
            ? const KeadaanMemuat(pesan: 'Memuat aset…')
            : _galat != null
            ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
            : RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    if (d!.adaFoto) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FotoPrivat(
                          keadaan: widget.keadaan,
                          fotoUrl: d.fotoUrl,
                          ikon: Icons.inventory_2_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      d.nama,
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${d.kode} · ${d.jumlah} ${d.satuan ?? 'unit'}'
                      '${d.pencatatanLabel == null ? '' : ' · ${d.pencatatanLabel}'}',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (d.dihapuskan)
                          Lencana('Dihapuskan', warna: tema.colorScheme.outline)
                        else if (d.pinjamTerlambat)
                          Lencana(
                            'Dipinjam · terlambat kembali',
                            warna: tema.colorScheme.error,
                          )
                        else if (d.dipinjam)
                          Lencana(
                            'Dipinjam ${d.jumlahDipinjam} ${d.satuan ?? 'unit'}',
                            warna: const Color(0xFFE67E22),
                          )
                        else
                          const Lencana('Tersedia', warna: Color(0xFF2E7D5B)),
                        if (d.kondisiLabel != null)
                          Lencana(
                            d.kondisiLabel!,
                            warna: tema.colorScheme.outline,
                          ),
                      ],
                    ),
                    const JudulKelompok('Data aset'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            _baris(tema, 'Kategori', d.kategoriLabel),
                            _baris(tema, 'Lokasi', d.lokasi),
                            _baris(tema, 'Penanggung jawab', d.penanggungJawab),
                            _baris(
                              tema,
                              'Tahun perolehan',
                              d.tahunPerolehan?.toString(),
                            ),
                            _baris(tema, 'Sumber perolehan', d.sumberPerolehan),
                            _baris(tema, 'Nilai perolehan', d.nilaiTampil),
                            _baris(tema, 'Keterangan', d.keterangan),
                            if (d.dihapuskan) ...[
                              _baris(
                                tema,
                                'Alasan penghapusan',
                                d.alasanPenghapusan,
                              ),
                              _baris(
                                tema,
                                'Tanggal penghapusan',
                                tanggalTampil(d.tanggalPenghapusan),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_bolehUbah && !d.dihapuskan) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _sibuk || d.jumlahTersedia <= 0
                            ? null
                            : _pinjamkan,
                        icon: const Icon(Icons.output_rounded),
                        label: Text(
                          d.jumlahTersedia <= 0
                              ? 'Sedang dipinjam, belum kembali'
                              : 'Pinjamkan aset',
                        ),
                      ),
                    ],
                    const JudulKelompok('Riwayat peminjaman'),
                    if (d.peminjaman.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Belum pernah dipinjam warga.'),
                        ),
                      )
                    else
                      for (final p in d.peminjaman) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.namaPeminjam,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (p.masihDipinjam)
                                      Lencana(
                                        p.terlambat
                                            ? 'Terlambat kembali'
                                            : 'Masih dipinjam',
                                        warna: p.terlambat
                                            ? tema.colorScheme.error
                                            : const Color(0xFFE67E22),
                                      )
                                    else
                                      const Lencana(
                                        'Sudah kembali',
                                        warna: Color(0xFF2E7D5B),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  [
                                    '${p.jumlah} ${d.satuan ?? 'unit'}',
                                    'pinjam ${tanggalTampil(p.tanggalPinjam)}',
                                    'rencana kembali '
                                        '${tanggalTampil(p.tanggalRencanaKembali)}',
                                    if (p.tanggalKembali != null)
                                      'kembali ${tanggalTampil(p.tanggalKembali)}',
                                    if (p.nomorHp != null) p.nomorHp!,
                                  ].join(' · '),
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: tema.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (p.keperluan != null) ...[
                                  const SizedBox(height: 6),
                                  Text('Keperluan: ${p.keperluan}'),
                                ],
                                if (p.kondisiKembaliLabel != null)
                                  Text(
                                    'Kondisi kembali: '
                                    '${p.kondisiKembaliLabel}'
                                    '${p.catatanKembali == null ? '' : ' · ${p.catatanKembali}'}',
                                  ),
                                if (_bolehUbah && p.masihDipinjam) ...[
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: _sibuk
                                        ? null
                                        : () => _kembalikan(p),
                                    icon: const Icon(
                                      Icons.assignment_return_rounded,
                                    ),
                                    label: const Text('Catat kembali'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    if (_bolehUbah && !d.dihapuskan) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _sibuk ? null : _hapuskan,
                        icon: Icon(
                          Icons.archive_outlined,
                          color: tema.colorScheme.error,
                        ),
                        label: Text(
                          'Hapuskan aset',
                          style: TextStyle(color: tema.colorScheme.error),
                        ),
                      ),
                    ],
                    if (_bolehUbah && d.dihapuskan) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _sibuk
                            ? null
                            : () => _jalankan(
                                () => widget.keadaan.api.pulihkanAset(
                                  widget.asetId,
                                ),
                                'Aset dipulihkan ke daftar aktif.',
                              ),
                        icon: const Icon(Icons.restore_rounded),
                        label: const Text('Pulihkan aset'),
                      ),
                    ],
                    if (_bolehHapus && d.dihapuskan) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _sibuk ? null : _hapusPermanen,
                        icon: Icon(
                          Icons.delete_forever_rounded,
                          color: tema.colorScheme.error,
                        ),
                        label: Text(
                          'Hapus permanen',
                          style: TextStyle(color: tema.colorScheme.error),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
