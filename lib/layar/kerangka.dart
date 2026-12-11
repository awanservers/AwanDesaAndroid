import 'package:material_ui/material_ui.dart';

import '../keadaan.dart';
import '../menu.dart';
import 'beranda.dart';
import 'inventaris.dart';
import 'konten.dart';
import 'keluarga.dart';
import 'pengaduan.dart';
import 'penduduk.dart';
import 'perangkat.dart';
import 'profil.dart';
import 'statistik.dart';
import 'surat.dart';

/// Kerangka utama: navigasi bawah Beranda/Penduduk/Surat/Pengaduan/Menu.
/// Tab modul yang izinnya tidak dimiliki tidak ditampilkan.
class LayarUtama extends StatefulWidget {
  const LayarUtama({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarUtama> createState() => _LayarUtamaState();
}

class _LayarUtamaState extends State<LayarUtama> {
  int _indeks = 0;

  void _bukaModul(ModulDesa modul) {
    if (modul.kunci == 'profil') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LayarProfil(keadaan: widget.keadaan)),
      );
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => _layarModul(modul)));
  }

  Widget _layarModul(ModulDesa modul) => switch (modul.kunci) {
    'penduduk' => LayarPenduduk(keadaan: widget.keadaan),
    'keluarga' => LayarKeluarga(keadaan: widget.keadaan),
    'surat' => LayarSurat(keadaan: widget.keadaan),
    'pengaduan' => LayarPengaduan(keadaan: widget.keadaan),
    'konten' => LayarKonten(keadaan: widget.keadaan),
    'inventaris' => LayarInventaris(keadaan: widget.keadaan),
    'perangkat' => LayarPerangkatDesa(keadaan: widget.keadaan),
    'statistik' => LayarStatistik(keadaan: widget.keadaan),
    _ => LayarBeranda(keadaan: widget.keadaan, bukaModul: _bukaModul),
  };

  @override
  Widget build(BuildContext context) {
    final sesi = widget.keadaan.sesi!;
    final tabModul = [
      'penduduk',
      'surat',
      'pengaduan',
    ].map(modulDariKunci).where((m) => sesi.punyaIzin(m.izinLihat!)).toList();

    final halaman = <Widget>[
      LayarBeranda(keadaan: widget.keadaan, bukaModul: _bukaModul),
      for (final modul in tabModul) _layarModul(modul),
      _LayarMenu(keadaan: widget.keadaan, bukaModul: _bukaModul),
    ];
    final indeksAman = _indeks.clamp(0, halaman.length - 1);

    return Scaffold(
      body: IndexedStack(index: indeksAman, children: halaman),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indeksAman,
        onDestinationSelected: (i) => setState(() => _indeks = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          for (final modul in tabModul)
            NavigationDestination(icon: Icon(modul.ikon), label: modul.label),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Menu',
          ),
        ],
      ),
    );
  }
}

class _LayarMenu extends StatelessWidget {
  const _LayarMenu({required this.keadaan, required this.bukaModul});

  final KeadaanApp keadaan;
  final void Function(ModulDesa modul) bukaModul;

  @override
  Widget build(BuildContext context) {
    final modulTampil = modulUntukIzin(keadaan.sesi!.izin);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Menu desa')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: modulTampil.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final modul = modulTampil[i];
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
                  color: modul.warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(modul.ikon, color: modul.warna, size: 26),
              ),
              title: Text(
                modul.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(modul.keterangan),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: tema.colorScheme.outline,
              ),
              onTap: () => bukaModul(modul),
            ),
          );
        },
      ),
    );
  }
}
