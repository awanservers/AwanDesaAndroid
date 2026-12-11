import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/hubungkan.dart';
import 'package:awandesa_android/layar/masuk.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget bungkus(Widget anak, {bool gelap = false}) => MaterialApp(
      theme: temaAwanDesa(Brightness.light),
      darkTheme: temaAwanDesa(Brightness.dark),
      themeMode: gelap ? ThemeMode.dark : ThemeMode.light,
      home: anak,
    );

void main() {
  testWidgets('layar hubungkan: QR + ketik alamat tampil', (tester) async {
    final keadaan = KeadaanApp(PenyimpananMemori());
    await tester.pumpWidget(bungkus(LayarHubungkan(keadaan: keadaan)));
    expect(find.text('AwanDesa'), findsOneWidget);
    expect(find.text('Hubungkan ke desa Anda'), findsOneWidget);
    expect(find.text('Pindai QR dari panel'), findsOneWidget);
    expect(find.text('Alamat website desa'), findsOneWidget);
  });

  testWidgets('layar masuk: identitas desa tampil sebelum sandi',
      (tester) async {
    final keadaan = KeadaanApp(PenyimpananMemori())
      ..alamatDesa = 'https://awandesa.biz.id'
      ..identitas = const IdentitasDesa(
        namaDesa: 'Durian',
        kecamatan: 'Prambanan',
        kabupaten: 'Klaten',
        provinsi: 'Jawa Tengah',
      );
    await tester.pumpWidget(bungkus(LayarMasuk(keadaan: keadaan)));
    expect(find.text('Desa Durian'), findsOneWidget);
    expect(find.textContaining('Kec. Prambanan'), findsOneWidget);
    expect(find.text('Nama pengguna'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    expect(find.text('Ganti desa'), findsOneWidget);
  });

  testWidgets('layar masuk tema gelap tidak error', (tester) async {
    final keadaan = KeadaanApp(PenyimpananMemori())
      ..alamatDesa = 'https://awandesa.biz.id'
      ..identitas = const IdentitasDesa(namaDesa: 'Durian');
    await tester.pumpWidget(
        bungkus(LayarMasuk(keadaan: keadaan), gelap: true));
    expect(find.text('Masuk'), findsOneWidget);
  });
}
