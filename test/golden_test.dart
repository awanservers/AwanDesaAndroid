import 'dart:convert';

import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/beranda.dart';
import 'package:awandesa_android/layar/hubungkan.dart';
import 'package:awandesa_android/layar/masuk.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

KeadaanApp keadaanContoh() {
  final k = KeadaanApp(PenyimpananMemori())
    ..alamatDesa = 'https://awandesa.biz.id'
    ..identitas = const IdentitasDesa(
      namaDesa: 'Durian',
      kecamatan: 'Prambanan',
      kabupaten: 'Klaten',
      provinsi: 'Jawa Tengah',
      versiWebapp: '0.9.0',
    )
    ..sesi = const SesiAkun(
      profil: ProfilAkun(
          id: 1, nama: 'Andrew Putra', username: 'andrew', peranLabel: 'Admin'),
      izin: [
        'penduduk.lihat', 'keluarga.lihat', 'surat.lihat', 'konten.lihat',
        'pengaduan.lihat', 'inventaris.lihat', 'perangkat.lihat',
        'statistik.lihat',
      ],
      identitas: IdentitasDesa(namaDesa: 'Durian'),
    );
  k.apiPengganti = KlienApi(
    alamatDasar: 'https://awandesa.biz.id',
    klien: MockClient((req) async {
      if (req.url.path.endsWith('/beranda')) {
        return http.Response(
            jsonEncode({
              'data': {
                'modul': {
                  'penduduk': {'aktif': 29, 'laki_laki': 16, 'perempuan': 13},
                  'keluarga': {'total': 10},
                  'surat': {'terbit_bulan_ini': 4},
                  'pengaduan': {'baru': 1},
                  'inventaris': {'total_aset': 24},
                },
                'statistik': null,
                'waktu_server': '2026-12-11T16:00:00+07:00',
              }
            }),
            200);
      }
      return http.Response(
          jsonEncode({
            'data': {'total': 1, 'items': []}
          }),
          200);
    }),
  );
  return k;
}

Widget bungkus(Widget anak, {bool gelap = false}) => MaterialApp(
      theme: temaAwanDesa(Brightness.light),
      darkTheme: temaAwanDesa(Brightness.dark),
      themeMode: gelap ? ThemeMode.dark : ThemeMode.light,
      home: anak,
    );

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3.0;
  });

  testWidgets('golden hubungkan', (tester) async {
    await tester.pumpWidget(
        bungkus(LayarHubungkan(keadaan: KeadaanApp(PenyimpananMemori()))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayarHubungkan),
        matchesGoldenFile('goldens/hubungkan.png'));
  });

  testWidgets('golden masuk', (tester) async {
    await tester.pumpWidget(bungkus(LayarMasuk(keadaan: keadaanContoh())));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(LayarMasuk), matchesGoldenFile('goldens/masuk.png'));
  });

  testWidgets('golden beranda terang', (tester) async {
    await tester.pumpWidget(bungkus(
        Scaffold(body: LayarBeranda(keadaan: keadaanContoh(), bukaModul: (_) {}))));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(LayarBeranda), matchesGoldenFile('goldens/beranda.png'));
  });

  testWidgets('golden beranda gelap', (tester) async {
    await tester.pumpWidget(bungkus(
        Scaffold(body: LayarBeranda(keadaan: keadaanContoh(), bukaModul: (_) {})),
        gelap: true));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayarBeranda),
        matchesGoldenFile('goldens/beranda-gelap.png'));
  });
}
