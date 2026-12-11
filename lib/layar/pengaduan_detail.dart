import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../api_layanan.dart';
import '../keadaan.dart';
import '../model_layanan.dart';
import 'bersama.dart';

/// Detail pengaduan: isi, foto privat, hubungi pengadu
/// (telepon/WA dari tautan API), tindak lanjut status+catatan,
/// hapus spam. Tombol sesuai izin pengaduan.*.
class LayarDetailPengaduan extends StatefulWidget {
  const LayarDetailPengaduan({
    super.key,
    required this.keadaan,
    required this.pengaduanId,
  });

  final KeadaanApp keadaan;
  final int pengaduanId;

  @override
  State<LayarDetailPengaduan> createState() => _LayarDetailPengaduanState();
}

class _LayarDetailPengaduanState extends State<LayarDetailPengaduan> {
  final _kontrolCatatan = TextEditingController();
  DetailPengaduan? _detail;
  String? _status;
  bool _memuat = true;
  bool _menyimpan = false;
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
  Map<String, List<String>> _galatServer = const {};

  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('pengaduan.ubah');
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('pengaduan.hapus');

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _kontrolCatatan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final d = await widget.keadaan.api.detailPengaduan(widget.pengaduanId);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _status = d.status;
        _kontrolCatatan.text = d.catatanInternal ?? '';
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

  Future<void> _bukaTautan(String? tautan, String nama) async {
    if (tautan == null) return;
    final uri = Uri.tryParse(tautan);
    var berhasil = false;
    if (uri != null) {
      try {
        berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        berhasil = false;
      }
    }
    if (!berhasil && mounted) {
      tampilPesan(context, 'Tidak bisa membuka $nama di HP ini.');
    }
  }

  Future<void> _simpan() async {
    if (_status == null) return;
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    try {
      final d = await widget.keadaan.api.ubahPengaduan(
        widget.pengaduanId,
        status: _status!,
        catatanInternal: _kontrolCatatan.text.trim().isEmpty
            ? null
            : _kontrolCatatan.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        // Balasan ubah-saja tanpa lihat tidak membawa detail;
        // pertahankan detail lama, perbarui statusnya saja.
        _detail = d.judul.isEmpty && _detail != null
            ? DetailPengaduan({..._detail!.j, 'status': d.status})
            : d;
        _status = _detail!.status;
        _menyimpan = false;
        _berubah = true;
      });
      tampilPesan(context, 'Pengaduan berhasil diperbarui.');
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galatServer = e.errors ?? const {};
      });
      if (e.errors == null) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  Future<void> _hapus() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: const Text('Hapus pengaduan ini?'),
        content: const Text(
          'Pengaduan beserta foto lampirannya dihapus permanen dan '
          'tercatat di log aktivitas. Gunakan untuk spam.',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    try {
      await widget.keadaan.api.hapusPengaduan(widget.pengaduanId);
      if (!mounted) return;
      tampilPesan(context, 'Pengaduan berhasil dihapus.');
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
          title: const Text('Detail pengaduan'),
          actions: [
            if (_bolehHapus && d != null)
              IconButton(
                tooltip: 'Hapus spam',
                onPressed: _hapus,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: _memuat
            ? const KeadaanMemuat(pesan: 'Memuat pengaduan…')
            : _galat != null
            ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
            : RefreshIndicator(
                onRefresh: _muat,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Text(
                      d!.judul,
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Lencana(
                          d.statusLabel ?? d.status,
                          warna: switch (d.status) {
                            'baru' => const Color(0xFFE67E22),
                            'diproses' => const Color(0xFF0A5CAB),
                            _ => const Color(0xFF2E7D5B),
                          },
                        ),
                        if (d.kategoriLabel != null)
                          Lencana(
                            d.kategoriLabel!,
                            warna: tema.colorScheme.outline,
                          ),
                      ],
                    ),
                    if (d.adaFoto) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FotoPrivat(
                          keadaan: widget.keadaan,
                          fotoUrl: d.fotoUrl,
                        ),
                      ),
                    ],
                    const JudulKelompok('Isi pengaduan'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(d.isi ?? '-'),
                      ),
                    ),
                    const JudulKelompok('Pengadu'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            BarisDetail('Nama', d.nama),
                            BarisDetail('Nomor HP', d.hp),
                            BarisDetail('Masuk', tanggalTampil(d.dibuatPada)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: d.tautanTel == null
                                ? null
                                : () => _bukaTautan(d.tautanTel, 'telepon'),
                            icon: const Icon(Icons.call_rounded),
                            label: const Text('Telepon'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: d.tautanWa == null
                                ? null
                                : () => _bukaTautan(d.tautanWa, 'WhatsApp'),
                            icon: const Icon(Icons.chat_rounded),
                            label: const Text('WhatsApp'),
                          ),
                        ),
                      ],
                    ),
                    const JudulKelompok('Tindak lanjut'),
                    if (_bolehUbah) ...[
                      PilihanTeksDropdown(
                        label: 'Status',
                        nilai: _status,
                        pilihan: d.statusPilihan.isEmpty
                            ? statusPengaduan
                            : d.statusPilihan,
                        galat: _galatServer['status']?.firstOrNull,
                        onChanged: (v) => setState(() => _status = v),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _kontrolCatatan,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Catatan tindak lanjut (internal)',
                          hintText: 'Hanya terlihat perangkat desa, tidak tampil publik.',
                          errorText:
                              _galatServer['catatan_internal']?.firstOrNull,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _menyimpan ? null : _simpan,
                        icon: _menyimpan
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(
                          _menyimpan ? 'Menyimpan…' : 'Simpan tindak lanjut',
                        ),
                      ),
                    ] else
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              BarisDetail('Status', d.statusLabel ?? d.status),
                              BarisDetail('Catatan', d.catatanInternal),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
