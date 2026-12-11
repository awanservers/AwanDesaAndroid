import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

Color warnaStatusPengumuman(String statusTampil) => switch (statusTampil) {
  'aktif' => const Color(0xFF2E7D5B),
  'belum_tampil' => const Color(0xFFE67E22),
  _ => const Color(0xFF5B7C99),
};

/// Tab Pengumuman: daftar berstatus aktif/belum tampil/
/// kedaluwarsa, CRUD sesuai izin.
class TabPengumuman extends StatefulWidget {
  const TabPengumuman({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabPengumuman> createState() => _TabPengumumanState();
}

class _TabPengumumanState extends State<TabPengumuman> {
  List<PengumumanDesa> _items = const [];
  bool _memuat = true;
  String? _galat;

  bool get _bolehTambah => widget.keadaan.sesi!.punyaIzin('konten.tambah');
  bool get _bolehUbah => widget.keadaan.sesi!.punyaIzin('konten.ubah');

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
      final hasil = await widget.keadaan.api.daftarPengumuman();
      if (mounted) {
        setState(() {
          _items = hasil;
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

  Future<void> _formulir([PengumumanDesa? awal]) async {
    PengumumanDesa? detail = awal;
    if (awal != null) {
      try {
        detail = await widget.keadaan.api.detailPengumuman(awal.id);
      } on GalatApi catch (e) {
        if (mounted) await tanganiGalat(context, widget.keadaan, e);
        return;
      }
    }
    if (!mounted) return;
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirPengumuman(
          keadaan: widget.keadaan,
          awal: detail,
          hanyaLihat: awal != null && !_bolehUbah,
        ),
      ),
    );
    if (berubah == true) await _muat();
  }

  String _masaTampil(PengumumanDesa p) {
    final mulai = p.mulaiTampil;
    final berakhir = p.berakhirTampil;
    if (mulai == null && berakhir == null) return 'Tampil tanpa batas waktu';
    if (mulai != null && berakhir != null) {
      return '${waktuKontenTampil(mulai)} s.d. '
          '${waktuKontenTampil(berakhir)}';
    }
    if (mulai != null) return 'Mulai ${waktuKontenTampil(mulai)}';
    return 'Sampai ${waktuKontenTampil(berakhir)}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat pengumuman…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : _items.isEmpty
          ? const KeadaanKosong(
              ikon: Icons.campaign_outlined,
              judul: 'Belum ada pengumuman',
              keterangan:
                  'Pengumuman untuk warga yang tampil di website desa '
                  'akan muncul di sini.',
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final p = _items[i];
                  final warna = warnaStatusPengumuman(p.statusTampil);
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
                        '${p.isi}\n${_masaTampil(p)}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Lencana(p.statusLabel, warna: warna),
                      onTap: () => _formulir(p),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () => _formulir(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pengumuman'),
            )
          : null,
    );
  }
}

/// Formulir tambah/ubah pengumuman; sisi masa tampil yang
/// kosong berarti tanpa batas di sisi itu.
class LayarFormulirPengumuman extends StatefulWidget {
  const LayarFormulirPengumuman({
    super.key,
    required this.keadaan,
    this.awal,
    this.hanyaLihat = false,
  });

  final KeadaanApp keadaan;
  final PengumumanDesa? awal;
  final bool hanyaLihat;

  @override
  State<LayarFormulirPengumuman> createState() =>
      _LayarFormulirPengumumanState();
}

class _LayarFormulirPengumumanState extends State<LayarFormulirPengumuman> {
  final _kunciForm = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.awal?.judul ?? '');
  late final _isi = TextEditingController(text: widget.awal?.isi ?? '');
  DateTime? _mulai;
  DateTime? _berakhir;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('konten.hapus');

  @override
  void initState() {
    super.initState();
    _mulai = waktuFormulirKeDateTime(widget.awal?.mulaiFormulir);
    _berakhir = waktuFormulirKeDateTime(widget.awal?.berakhirFormulir);
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final body = <String, dynamic>{
      'judul': _judul.text.trim(),
      'isi': _isi.text.trim(),
      'mulai_tampil_pada': _mulai == null ? null : dateTimeKeFormulir(_mulai!),
      'berakhir_tampil_pada': _berakhir == null
          ? null
          : dateTimeKeFormulir(_berakhir!),
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahPengumuman(widget.awal!.id, body);
      } else {
        await widget.keadaan.api.tambahPengumuman(body);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Pengumuman berhasil diperbarui.' : 'Pengumuman ditambahkan.',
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

  Future<void> _hapus() async {
    final setuju = await dialogHapusKonten(
      context,
      judul: 'Hapus pengumuman ini?',
      keterangan:
          'Pengumuman "${widget.awal!.judul}" dihapus permanen dan '
          'tercatat di log aktivitas.',
    );
    if (!setuju || !mounted) return;
    try {
      await widget.keadaan.api.hapusPengumuman(widget.awal!.id);
      if (!mounted) return;
      tampilPesan(context, 'Pengumuman berhasil dihapus.');
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final aktif = !widget.hanyaLihat;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.hanyaLihat
              ? 'Detail pengumuman'
              : _ubah
              ? 'Ubah pengumuman'
              : 'Tambah pengumuman',
        ),
        actions: [
          if (_ubah && _bolehHapus)
            IconButton(
              tooltip: 'Hapus pengumuman',
              onPressed: _hapus,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            if (_ubah) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Lencana(
                  widget.awal!.statusLabel,
                  warna: warnaStatusPengumuman(widget.awal!.statusTampil),
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _judul,
              enabled: aktif,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Judul pengumuman',
                errorText: _galat('judul'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Judul pengumuman wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _isi,
              enabled: aktif,
              maxLines: 8,
              minLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Isi pengumuman',
                alignLabelWithHint: true,
                errorText: _galat('isi'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Isi pengumuman wajib diisi.'
                  : null,
            ),
            const JudulKelompok('Masa tampil di website'),
            KolomWaktuKonten(
              label: 'Mulai tampil (opsional)',
              nilai: _mulai,
              aktif: aktif,
              bolehKosong: true,
              petunjukKosong: 'Kosong = langsung tampil',
              galat: _galat('mulai_tampil_pada'),
              onChanged: (v) => setState(() => _mulai = v),
            ),
            const SizedBox(height: 14),
            KolomWaktuKonten(
              label: 'Berakhir tampil (opsional)',
              nilai: _berakhir,
              aktif: aktif,
              bolehKosong: true,
              petunjukKosong: 'Kosong = tanpa batas akhir',
              galat: _galat('berakhir_tampil_pada'),
              onChanged: (v) => setState(() => _berakhir = v),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Pengumuman yang belum mulai atau sudah kedaluwarsa '
                'tidak tampil di website publik.',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (aktif) ...[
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
                label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan pengumuman'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
