import 'package:material_ui/material_ui.dart';

import '../keadaan.dart';
import 'agenda.dart';
import 'artikel.dart';
import 'galeri.dart';
import 'kategori_artikel.dart';
import 'pengumuman.dart';
import 'sambutan.dart';

/// Menu Konten bertab: Artikel, Kategori, Galeri, Agenda,
/// Pengumuman, Sambutan. Tab dimuat saat pertama dibuka
/// agar tidak menembak enam endpoint sekaligus.
class LayarKonten extends StatefulWidget {
  const LayarKonten({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarKonten> createState() => _LayarKontenState();
}

class _LayarKontenState extends State<LayarKonten>
    with SingleTickerProviderStateMixin {
  static const _tab = [
    ('Artikel', Icons.article_rounded),
    ('Kategori', Icons.label_rounded),
    ('Galeri', Icons.photo_library_rounded),
    ('Agenda', Icons.event_rounded),
    ('Pengumuman', Icons.campaign_rounded),
    ('Sambutan', Icons.waving_hand_rounded),
  ];

  late final TabController _kontrol;
  final Set<int> _pernahDibuka = {0};

  @override
  void initState() {
    super.initState();
    _kontrol = TabController(length: _tab.length, vsync: this)
      ..addListener(() {
        if (!_kontrol.indexIsChanging &&
            !_pernahDibuka.contains(_kontrol.index)) {
          setState(() => _pernahDibuka.add(_kontrol.index));
        }
      });
  }

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  Widget _isiTab(int i) {
    if (!_pernahDibuka.contains(i)) return const SizedBox.shrink();
    final keadaan = widget.keadaan;
    return switch (i) {
      0 => TabArtikel(keadaan: keadaan),
      1 => TabKategoriArtikel(keadaan: keadaan),
      2 => TabGaleri(keadaan: keadaan),
      3 => TabAgenda(keadaan: keadaan),
      4 => TabPengumuman(keadaan: keadaan),
      _ => TabSambutan(keadaan: keadaan),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konten'),
        bottom: TabBar(
          controller: _kontrol,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [for (final t in _tab) Tab(icon: Icon(t.$2), text: t.$1)],
        ),
      ),
      body: TabBarView(
        controller: _kontrol,
        children: [for (var i = 0; i < _tab.length; i++) _isiTab(i)],
      ),
    );
  }
}
