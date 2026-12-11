import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import 'bersama.dart';
import 'konten_bersama.dart';

/// Tab Sambutan: sambutan kepala desa + foto sampul beranda.
/// Baca konten.lihat, simpan konten.ubah.
class TabSambutan extends StatefulWidget {
  const TabSambutan({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<TabSambutan> createState() => _TabSambutanState();
}

class _TabSambutanState extends State<TabSambutan> {
  final _sambutan = TextEditingController();
  SambutanDesa? _data;
  String? _sampulBaruPath;
  bool _hapusSampul = false;
  bool _memuat = true;
  bool _menyimpan = false;
  String? _galat;
  Map<String, List<String>> _galatServer = const {};

  bool get _bolehUbah =>
      widget.keadaan.sesi!.punyaIzin('konten.ubah') &&
      (_data?.bolehUbah ?? true);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _sambutan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final d = await widget.keadaan.api.sambutan();
      if (mounted) {
        setState(() {
          _data = d;
          _sambutan.text = d.sambutan ?? '';
          _sampulBaruPath = null;
          _hapusSampul = false;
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

  String? _galatKolom(String kolom) => _galatServer[kolom]?.firstOrNull;

  Future<void> _simpan() async {
    setState(() {
      _menyimpan = true;
      _galatServer = const {};
    });
    final kolom = <String, String>{
      if (_sambutan.text.trim().isNotEmpty)
        'sambutan_kepala_desa': _sambutan.text.trim(),
      if (_hapusSampul) 'hapus_foto_sampul': '1',
    };
    try {
      final d = await widget.keadaan.api.simpanSambutan(
        kolom,
        sampulPath: _sampulBaruPath,
      );
      if (!mounted) return;
      setState(() {
        _data = d;
        _sambutan.text = d.sambutan ?? '';
        _sampulBaruPath = null;
        _hapusSampul = false;
        _menyimpan = false;
      });
      tampilPesan(context, 'Sambutan dan foto sampul beranda disimpan.');
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galatServer = e.errors ?? const {};
      });
      if (e.errors == null) await tanganiGalat(context, widget.keadaan, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    if (_memuat) return const KeadaanMemuat(pesan: 'Memuat sambutan…');
    if (_galat != null) return KeadaanGagal(pesan: _galat!, cobaLagi: _muat);
    final d = _data!;
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'Foto sampul beranda',
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Foto besar di beranda website desa.',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (_bolehUbah)
            PemilihFotoKonten(
              keadaan: widget.keadaan,
              fotoBaruPath: _sampulBaruPath,
              fotoLamaUrl: _hapusSampul ? null : d.fotoSampulUrl,
              galat: _galatKolom('foto_sampul'),
              onPilih: (path) => setState(() {
                _sampulBaruPath = path;
                _hapusSampul = false;
              }),
              onHapus: () => setState(() {
                _sampulBaruPath = null;
                _hapusSampul = true;
              }),
            )
          else if (d.fotoSampulUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FotoPrivat(
                keadaan: widget.keadaan,
                fotoUrl: d.fotoSampulUrl,
                tinggi: 200,
              ),
            )
          else
            const KeadaanKosong(
              ikon: Icons.image_outlined,
              judul: 'Belum ada foto sampul',
              keterangan: 'Foto sampul beranda belum dipasang.',
            ),
          const JudulKelompok('Sambutan kepala desa'),
          if (d.namaKepalaDesa != null) ...[
            BarisDetail('Kepala Desa', d.namaKepalaDesa),
            Text(
              'Nama kepala desa diubah lewat Pengaturan Desa di panel web.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _sambutan,
            enabled: _bolehUbah,
            maxLines: 10,
            minLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Isi sambutan',
              hintText: 'Assalamu’alaikum warahmatullahi wabarakatuh…',
              alignLabelWithHint: true,
              errorText: _galatKolom('sambutan_kepala_desa'),
            ),
          ),
          if (_bolehUbah) ...[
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
              label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan sambutan'),
            ),
          ] else ...[
            const SizedBox(height: 16),
            Text(
              'Akun Anda hanya dapat melihat sambutan. '
              'Membutuhkan izin konten.ubah untuk mengubah.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
