import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../keadaan.dart';
import '../menu.dart';
import '../tema.dart';
import 'notifikasi.dart';

/// Beranda: header gradasi melengkung, kartu ringkasan, grid menu.
class LayarBeranda extends StatefulWidget {
  const LayarBeranda({
    super.key,
    required this.keadaan,
    required this.bukaModul,
  });

  final KeadaanApp keadaan;
  final void Function(ModulDesa modul) bukaModul;

  @override
  State<LayarBeranda> createState() => _LayarBerandaState();
}

class _LayarBerandaState extends State<LayarBeranda> {
  Map<String, dynamic>? _data;
  int _totalNotifikasi = 0;
  bool _memuat = true;
  String? _galat;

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
      final data = await widget.keadaan.api.beranda();
      final notif = await widget.keadaan.api.notifikasi();
      if (!mounted) return;
      setState(() {
        _data = data;
        _totalNotifikasi = notif.total;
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

  Map<String, dynamic>? _modul(String kunci) {
    final modul = (_data?['modul'] as Map?)?.cast<String, dynamic>();
    final isi = modul?[kunci];
    return isi is Map ? isi.cast<String, dynamic>() : null;
  }

  int? _angka(Map<String, dynamic>? peta, String kunci) =>
      (peta?[kunci] as num?)?.toInt();

  @override
  Widget build(BuildContext context) {
    final keadaan = widget.keadaan;
    final sesi = keadaan.sesi!;
    final identitas = keadaan.identitas;
    final tema = Theme.of(context);
    final modulTampil = modulUntukIzin(sesi.izin);

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: WarnaDesa.gradasiHeader,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.paddingOf(context).top + 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: identitas?.logoUrl != null
                          ? Image.network(identitas!.logoUrl!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                  Icons.account_balance_rounded,
                                  color: WarnaDesa.biru))
                          : const Icon(Icons.account_balance_rounded,
                              color: WarnaDesa.biru),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Desa ${identitas?.namaDesa ?? ''}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800)),
                          Text(
                            identitas?.wilayah ?? '',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              LayarNotifikasi(keadaan: keadaan),
                        ),
                      ),
                      icon: Badge(
                        isLabelVisible: _totalNotifikasi > 0,
                        label: Text('$_totalNotifikasi'),
                        child: const Icon(Icons.notifications_rounded,
                            color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Halo, ${sesi.profil.nama}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                Text(
                  sesi.profil.peranLabel ?? 'Perangkat desa',
                  style:
                      TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_memuat)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_galat != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(Icons.cloud_off_rounded,
                              size: 40, color: tema.colorScheme.error),
                          const SizedBox(height: 12),
                          Text(_galat!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _muat,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  _kartuRingkasan(context),
                  const SizedBox(height: 24),
                ],
                Text('Menu desa',
                    style: tema.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: modulTampil.length,
                  itemBuilder: (context, i) {
                    final modul = modulTampil[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => widget.bukaModul(modul),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: modul.warna.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(modul.ikon,
                                color: modul.warna, size: 28),
                          ),
                          const SizedBox(height: 8),
                          Text(modul.label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuRingkasan(BuildContext context) {
    final penduduk = _modul('penduduk');
    final keluarga = _modul('keluarga');
    final surat = _modul('surat');
    final pengaduan = _modul('pengaduan');
    final inventaris = _modul('inventaris');
    final tema = Theme.of(context);

    final sel = <({String label, int? nilai, IconData ikon})>[
      if (penduduk != null)
        (
          label: 'Penduduk aktif',
          nilai: _angka(penduduk, 'aktif'),
          ikon: Icons.people_alt_rounded
        ),
      if (keluarga != null)
        (
          label: 'Keluarga',
          nilai: _angka(keluarga, 'total'),
          ikon: Icons.family_restroom_rounded
        ),
      if (surat != null)
        (
          label: 'Surat bulan ini',
          nilai: _angka(surat, 'terbit_bulan_ini'),
          ikon: Icons.markunread_mailbox_rounded
        ),
      if (pengaduan != null)
        (
          label: 'Pengaduan baru',
          nilai: _angka(pengaduan, 'baru'),
          ikon: Icons.campaign_rounded
        ),
      if (inventaris != null)
        (
          label: 'Aset desa',
          nilai: _angka(inventaris, 'total_aset'),
          ikon: Icons.inventory_2_rounded
        ),
    ];

    if (sel.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Akun Anda belum punya izin melihat ringkasan modul. '
            'Minta admin desa mengatur peran akun di panel web.',
            style: tema.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < sel.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 68),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: WarnaDesa.biru.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(sel[i].ikon, color: WarnaDesa.biru, size: 22),
                ),
                title: Text(sel[i].label),
                trailing: Text(
                  sel[i].nilai?.toString() ?? '—',
                  style: tema.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
