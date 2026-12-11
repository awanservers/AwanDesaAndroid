import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../api_konten.dart';
import '../keadaan.dart';
import '../model_konten.dart';
import '../tema.dart';
import 'bersama.dart';

/// Statistik info saja: angka lengkap API per bagian.
/// Sebaran per dusun batang mendatar cyan sederhana dengan
/// jumlah + persen; tanpa lingkaran warna-warni/3D.
class LayarStatistik extends StatefulWidget {
  const LayarStatistik({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarStatistik> createState() => _LayarStatistikState();
}

class _LayarStatistikState extends State<LayarStatistik> {
  StatistikDesa? _data;
  bool _memuat = true;
  String? _galat;
  DateTime? _acuan;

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
      final tanggal = _acuan == null
          ? null
          : '${_acuan!.year}-${_acuan!.month.toString().padLeft(2, '0')}-'
                '${_acuan!.day.toString().padLeft(2, '0')}';
      final d = await widget.keadaan.api.statistik(tanggal: tanggal);
      if (mounted) {
        setState(() {
          _data = d;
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

  Future<void> _pilihAcuan() async {
    final sekarang = DateTime.now();
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _acuan ?? sekarang,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Tanggal acuan statistik',
    );
    if (dipilih == null) return;
    setState(() => _acuan = dipilih);
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik'),
        actions: [
          IconButton(
            tooltip: 'Tanggal acuan',
            onPressed: _pilihAcuan,
            icon: const Icon(Icons.calendar_month_rounded),
          ),
        ],
      ),
      body: _memuat
          ? const KeadaanMemuat(pesan: 'Memuat statistik…')
          : _galat != null
          ? KeadaanGagal(pesan: _galat!, cobaLagi: _muat)
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: _isi(context, _data!),
              ),
            ),
    );
  }

  List<Widget> _isi(BuildContext context, StatistikDesa d) {
    final tema = Theme.of(context);
    return [
      Text(
        'Penduduk aktif per ${tanggalTampil(d.tanggalAcuan)}',
        style: tema.textTheme.bodyMedium?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: WarnaDesa.gradasiHeader,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${d.totalAktif}',
                    style: tema.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'penduduk aktif',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Laki-laki ${d.lakiLaki}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Perempuan ${d.perempuan}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${d.totalKeluarga} keluarga',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: _kartuAngka(context, 'Dusun', d.jumlahDusun)),
          const SizedBox(width: 10),
          Expanded(child: _kartuAngka(context, 'RW', d.jumlahRw)),
          const SizedBox(width: 10),
          Expanded(child: _kartuAngka(context, 'RT', d.jumlahRt)),
          const SizedBox(width: 10),
          Expanded(
            child: _kartuAngka(context, 'Tanpa kepala', d.keluargaTanpaKepala),
          ),
        ],
      ),
      _bagian(
        context,
        'Penduduk per dusun',
        d.kategori('wilayah'),
        warna: const Color(0xFF00ACC1),
      ),
      _bagian(context, 'Jenis kelamin', d.kategori('jenis_kelamin')),
      _bagian(context, 'Kelompok umur', d.kategori('umur')),
      _bagian(context, 'Agama', d.kategori('agama')),
      _bagian(context, 'Pendidikan', d.kategori('pendidikan')),
      _bagian(context, 'Pekerjaan', d.kategori('pekerjaan')),
      _bagian(context, 'Status perkawinan', d.kategori('status_perkawinan')),
      _bagian(
        context,
        'Peristiwa bulan acuan',
        d.peristiwaBulanIni,
        pakaiPersen: false,
        keterangan:
            'Kejadian yang dicatat pada bulan tanggal acuan, '
            'termasuk meninggal dan pindah keluar.',
      ),
      _bagian(
        context,
        'Data belum lengkap',
        d.dataBelumLengkap,
        pakaiPersen: false,
        keterangan: 'Penduduk aktif yang datanya masih perlu dilengkapi.',
      ),
    ];
  }

  Widget _kartuAngka(BuildContext context, String label, int nilai) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              '$nilai',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bagian(
    BuildContext context,
    String judul,
    List<BarisStatistik> baris, {
    Color warna = WarnaDesa.biruMuda,
    bool pakaiPersen = true,
    String? keterangan,
  }) {
    final tema = Theme.of(context);
    final terbesar = baris.fold<int>(
      0,
      (maks, b) => b.jumlah > maks ? b.jumlah : maks,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulKelompok(judul),
        if (keterangan != null) ...[
          Text(
            keterangan,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: baris.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Belum ada data.'),
                  )
                : Column(
                    children: [
                      for (final b in baris)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(b.label)),
                                  const SizedBox(width: 12),
                                  Text(
                                    pakaiPersen
                                        ? '${b.jumlah} · ${b.persenLabel}'
                                        : '${b.jumlah}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: terbesar == 0
                                      ? 0
                                      : b.jumlah / terbesar,
                                  minHeight: 8,
                                  color: warna,
                                  backgroundColor: warna.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
