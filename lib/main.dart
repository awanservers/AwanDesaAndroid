import 'package:material_ui/material_ui.dart';

import 'keadaan.dart';
import 'layar/hubungkan.dart';
import 'layar/kerangka.dart';
import 'layar/masuk.dart';
import 'penyimpanan.dart';
import 'tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AplikasiAwanDesa(keadaan: KeadaanApp(PenyimpananPerangkat())));
}

class AplikasiAwanDesa extends StatefulWidget {
  const AplikasiAwanDesa({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<AplikasiAwanDesa> createState() => _AplikasiAwanDesaState();
}

class _AplikasiAwanDesaState extends State<AplikasiAwanDesa> {
  @override
  void initState() {
    super.initState();
    widget.keadaan.mulai();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.keadaan,
      builder: (context, _) {
        final keadaan = widget.keadaan;
        return MaterialApp(
          title: 'AwanDesa',
          debugShowCheckedModeBanner: false,
          theme: temaAwanDesa(Brightness.light),
          darkTheme: temaAwanDesa(Brightness.dark),
          themeMode: keadaan.gelap ? ThemeMode.dark : ThemeMode.light,
          home: switch (keadaan.tahap) {
            TahapApp.memuat => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            TahapApp.hubungkanDesa => LayarHubungkan(keadaan: keadaan),
            TahapApp.masuk => LayarMasuk(keadaan: keadaan),
            TahapApp.utama => LayarUtama(keadaan: keadaan),
          },
        );
      },
    );
  }
}
