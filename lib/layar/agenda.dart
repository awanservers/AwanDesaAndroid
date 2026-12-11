import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

/// Tab Agenda: daftar mendatang/lampau, CRUD sesuai izin.
class TabAgenda extends StatefulWidget {
  const TabAgenda({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabAgenda> createState() => _TabAgendaState();
}

class _TabAgendaState extends State<TabAgenda> {
  List<AgendaDesa> _items = const [];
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
      final hasil = await widget.keadaan.api.daftarAgenda();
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

  Future<void> _formulir([AgendaDesa? awal]) async {
    // Detail membawa waktu bentuk isian formulir.
    AgendaDesa? detail = awal;
    if (awal != null) {
      try {
        detail = await widget.keadaan.api.detailAgenda(awal.id);
      } on GalatApi catch (e) {
        if (mounted) await tanganiGalat(context, widget.keadaan, e);
        return;
      }
    }
    if (!mounted) return;
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormulirAgenda(
          keadaan: widget.keadaan,
          awal: detail,
          hanyaLihat: awal != null && !_bolehUbah,
        ),
      ),
    );
    if (berubah == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat agenda…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : _items.isEmpty
          ? const KeadaanKosong(
              ikon: Icons.event_outlined,
              judul: 'Belum ada agenda',
              keterangan:
                  'Agenda kegiatan desa yang tampil di website desa '
                  'akan muncul di sini.',
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final a = _items[i];
                  final warna = a.mendatang
                      ? const Color(0xFF0E7CC4)
                      : tema.colorScheme.outline;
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
                        child: Icon(Icons.event_rounded, color: warna),
                      ),
                      title: Text(
                        a.judul,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [
                          waktuKontenTampil(a.mulaiTampil),
                          if (a.selesaiTampil != null)
                            's.d. ${waktuKontenTampil(a.selesaiTampil)}',
                          if (a.lokasi != null) a.lokasi!,
                        ].join(' · '),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Lencana(
                        a.mendatang ? 'Mendatang' : 'Lampau',
                        warna: warna,
                      ),
                      onTap: () => _formulir(a),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () => _formulir(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agenda'),
            )
          : null,
    );
  }
}

/// Formulir tambah/ubah agenda; selesai sebelum mulai
/// ditolak server dan galatnya tampil di kolom selesai.
class LayarFormulirAgenda extends StatefulWidget {
  const LayarFormulirAgenda({
    super.key,
    required this.keadaan,
    this.awal,
    this.hanyaLihat = false,
  });

  final KeadaanApp keadaan;
  final AgendaDesa? awal;
  final bool hanyaLihat;

  @override
  State<LayarFormulirAgenda> createState() => _LayarFormulirAgendaState();
}

class _LayarFormulirAgendaState extends State<LayarFormulirAgenda> {
  final _kunciForm = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.awal?.judul ?? '');
  late final _lokasi = TextEditingController(text: widget.awal?.lokasi ?? '');
  late final _keterangan = TextEditingController(
    text: widget.awal?.keterangan ?? '',
  );
  DateTime? _mulai;
  DateTime? _selesai;
  bool _menyimpan = false;
  Map<String, List<String>> _galatServer = const {};

  bool get _ubah => widget.awal != null;
  bool get _bolehHapus => widget.keadaan.sesi!.punyaIzin('konten.hapus');

  @override
  void initState() {
    super.initState();
    _mulai = waktuFormulirKeDateTime(widget.awal?.mulaiFormulir);
    _selesai = waktuFormulirKeDateTime(widget.awal?.selesaiFormulir);
  }

  @override
  void dispose() {
    _judul.dispose();
    _lokasi.dispose();
    _keterangan.dispose();
    super.dispose();
  }

  String? _galat(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    if (!(_kunciForm.currentState?.validate() ?? false)) return;
    if (_mulai == null) {
      setState(() {
        _galatServer = const {
          'mulai_pada': ['Waktu mulai wajib diisi.'],
        };
      });
      return;
    }
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final body = <String, dynamic>{
      'judul': _judul.text.trim(),
      'mulai_pada': dateTimeKeFormulir(_mulai!),
      'selesai_pada': _selesai == null ? null : dateTimeKeFormulir(_selesai!),
      'lokasi': _lokasi.text.trim().isEmpty ? null : _lokasi.text.trim(),
      'keterangan': _keterangan.text.trim().isEmpty
          ? null
          : _keterangan.text.trim(),
    };
    try {
      if (_ubah) {
        await widget.keadaan.api.ubahAgenda(widget.awal!.id, body);
      } else {
        await widget.keadaan.api.tambahAgenda(body);
      }
      if (!mounted) return;
      tampilPesan(
        context,
        _ubah ? 'Agenda berhasil diperbarui.' : 'Agenda ditambahkan.',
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
      judul: 'Hapus agenda ini?',
      keterangan:
          'Agenda "${widget.awal!.judul}" dihapus permanen dan '
          'tercatat di log aktivitas.',
    );
    if (!setuju || !mounted) return;
    try {
      await widget.keadaan.api.hapusAgenda(widget.awal!.id);
      if (!mounted) return;
      tampilPesan(context, 'Agenda berhasil dihapus.');
      Navigator.pop(context, true);
    } on GalatApi catch (e) {
      if (mounted) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aktif = !widget.hanyaLihat;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.hanyaLihat
              ? 'Detail agenda'
              : _ubah
              ? 'Ubah agenda'
              : 'Tambah agenda',
        ),
        actions: [
          if (_ubah && _bolehHapus)
            IconButton(
              tooltip: 'Hapus agenda',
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
            TextFormField(
              controller: _judul,
              enabled: aktif,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Judul agenda',
                hintText: 'Mis. Musyawarah perencanaan desa',
                errorText: _galat('judul'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Judul agenda wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            KolomWaktuKonten(
              label: 'Waktu mulai',
              nilai: _mulai,
              aktif: aktif,
              galat: _galat('mulai_pada'),
              onChanged: (v) => setState(() => _mulai = v),
            ),
            const SizedBox(height: 14),
            KolomWaktuKonten(
              label: 'Waktu selesai (opsional)',
              nilai: _selesai,
              aktif: aktif,
              bolehKosong: true,
              petunjukKosong: 'Kosong = agenda sesaat',
              galat: _galat('selesai_pada'),
              onChanged: (v) => setState(() => _selesai = v),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _lokasi,
              enabled: aktif,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Lokasi',
                hintText: 'Mis. Balai Desa',
                errorText: _galat('lokasi'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _keterangan,
              enabled: aktif,
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Keterangan',
                alignLabelWithHint: true,
                errorText: _galat('keterangan'),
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
                label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan agenda'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
