import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_surat.dart';
import '../keadaan.dart';
import '../model_surat.dart';
import 'bersama.dart';
import 'lembar_surat.dart';

/// Detail arsip surat: lembar snapshot, cetak PDF A4/F4,
/// batal beralasan (izin surat.ubah, hanya yang masih terbit).
class LayarDetailSurat extends StatefulWidget {
  const LayarDetailSurat({
    super.key,
    required this.keadaan,
    required this.suratId,
  });

  final KeadaanApp keadaan;
  final int suratId;

  @override
  State<LayarDetailSurat> createState() => _LayarDetailSuratState();
}

class _LayarDetailSuratState extends State<LayarDetailSurat> {
  DetailSurat? _detail;
  String? _galat;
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

  bool get _bolehBatal => widget.keadaan.sesi!.punyaIzin('surat.ubah');

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final detail = await widget.keadaan.api.detailSurat(widget.suratId);
      if (mounted) setState(() => _detail = detail);
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
        return;
      }
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _cetak() async {
    final kertas = await dialogPilihKertas(context);
    if (kertas == null || !mounted) return;
    setState(() => _sibuk = true);
    try {
      final berkas = await widget.keadaan.api.cetakSurat(
        widget.suratId,
        kertas: kertas,
      );
      if (mounted) await tawarkanBerkas(context, berkas);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _batal() async {
    final alasan = await _dialogAlasanBatal();
    if (alasan == null || !mounted) return;
    setState(() => _sibuk = true);
    try {
      final detail = await widget.keadaan.api.batalSurat(
        widget.suratId,
        alasan,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _berubah = true;
      });
      tampilPesan(
        context,
        'Surat ${detail.nomorLengkap ?? ''} dibatalkan. '
        'Nomor tersebut tidak dipakai ulang.',
      );
    } on GalatApi catch (e) {
      if (!mounted) return;
      final pesan = e.galatKolom('alasan_batal') ?? e.pesan;
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
      } else {
        tampilPesan(context, pesan);
      }
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<String?> _dialogAlasanBatal() async {
    final kontrol = TextEditingController();
    String? galat;
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          icon: Icon(
            Icons.cancel_outlined,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Batalkan surat ini?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Surat ${_detail?.nomorLengkap ?? ''} ditandai dibatalkan '
                'dan tetap tersimpan di arsip. Nomornya tidak dipakai ulang.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: kontrol,
                autofocus: true,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Alasan pembatalan',
                  errorText: galat,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tidak jadi'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                minimumSize: const Size(0, 44),
              ),
              onPressed: () {
                if (kontrol.text.trim().isEmpty) {
                  setState(() => galat = 'Alasan pembatalan wajib diisi.');
                  return;
                }
                Navigator.pop(context, kontrol.text.trim());
              },
              child: const Text('Batalkan surat'),
            ),
          ],
        ),
      ),
    );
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
          title: const Text('Detail surat'),
          actions: [
            IconButton(
              tooltip: 'Cetak PDF',
              onPressed: d == null || _sibuk ? null : _cetak,
              icon: const Icon(Icons.print_rounded),
            ),
          ],
        ),
        body: _galat != null
            ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
            : d == null
            ? const KeadaanMemuat(pesan: 'Memuat arsip surat…')
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          BarisDetail('Nomor', d.nomorLengkap),
                          BarisDetail('Jenis', d.jenisNama),
                          BarisDetail(
                            'Warga',
                            d.sumberManual
                                ? '${d.namaWarga ?? '-'} (belum tercatat)'
                                : d.namaWarga,
                          ),
                          BarisDetail('Keperluan', d.keperluan),
                          BarisDetail('Tanggal', d.tanggalLabel),
                          BarisDetail('Penerbit', d.penerbitNama),
                          BarisDetail(
                            'Status',
                            d.dibatalkan ? 'Dibatalkan' : 'Terbit',
                          ),
                          if (d.dibatalkan) ...[
                            BarisDetail('Alasan batal', d.alasanBatal),
                            BarisDetail('Dibatalkan', d.dibatalkanLabel),
                          ],
                          for (final isian in d.isianTambahan)
                            BarisDetail(isian.label, isian.nilai),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LembarSurat(
                    kop: d.kop,
                    jenisNama: d.jenisNama,
                    nomorLengkap: d.nomorLengkap,
                    tanggalLabel: d.tanggalLabel,
                    isiHtml: d.isiHtml,
                    penandatangan: d.penandatangan,
                    dibatalkan: d.dibatalkan,
                    alasanBatal: d.alasanBatal,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _sibuk ? null : _cetak,
                    icon: const Icon(Icons.print_rounded),
                    label: Text(_sibuk ? 'Menyiapkan PDF…' : 'Cetak PDF'),
                  ),
                  if (_bolehBatal && !d.dibatalkan) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _sibuk ? null : _batal,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tema.colorScheme.error,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Batalkan surat'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
