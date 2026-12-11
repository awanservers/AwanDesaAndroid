import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../keadaan.dart';
import '../model.dart';

class LayarNotifikasi extends StatefulWidget {
  const LayarNotifikasi({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarNotifikasi> createState() => _LayarNotifikasiState();
}

class _LayarNotifikasiState extends State<LayarNotifikasi> {
  List<ItemNotifikasi>? _items;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final hasil = await widget.keadaan.api.notifikasi();
      if (mounted) setState(() => _items = hasil.items);
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
        return;
      }
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: _galat != null
          ? _pesanTengah(
              ikon: Icons.cloud_off_rounded,
              teks: _galat!,
              tombol: FilledButton.icon(
                onPressed: _muat,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            )
          : _items == null
              ? const Center(child: CircularProgressIndicator())
              : _items!.isEmpty
                  ? _pesanTengah(
                      ikon: Icons.notifications_off_rounded,
                      teks: 'Tidak ada notifikasi. Pengaduan baru dan aset '
                          'terlambat kembali akan tampil di sini.',
                    )
                  : RefreshIndicator(
                      onRefresh: _muat,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: _items!.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final item = _items![i];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Icon(
                                item.jenis == 'pengaduan'
                                    ? Icons.campaign_rounded
                                    : Icons.schedule_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              title: Text(item.judul,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(item.keterangan),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }

  Widget _pesanTengah(
      {required IconData ikon, required String teks, Widget? tombol}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(teks, textAlign: TextAlign.center),
            if (tombol != null) ...[const SizedBox(height: 20), tombol],
          ],
        ),
      ),
    );
  }
}
