import 'dart:convert';
import 'dart:io';

import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/api_layanan.dart';
import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/inventaris.dart';
import 'package:awandesa_android/layar/inventaris_detail.dart';
import 'package:awandesa_android/layar/pengaduan.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/model_layanan.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const izinPenuh = [
  'pengaduan.lihat',
  'pengaduan.ubah',
  'pengaduan.hapus',
  'inventaris.lihat',
  'inventaris.tambah',
  'inventaris.ubah',
  'inventaris.hapus',
  'inventaris.ekspor',
];

http.Response json(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> barisPengaduan() => {
  'id': 3,
  'judul': 'Jalan berlubang di Krajan',
  'nama': 'Sari Wulandari',
  'kategori': 'infrastruktur',
  'kategori_label': 'Infrastruktur',
  'status': 'baru',
  'status_label': 'Baru',
  'ada_foto': true,
  'created_at': '2026-12-10T08:00:00+07:00',
};

Map<String, dynamic> detailPengaduan({String status = 'baru'}) => {
  ...barisPengaduan(),
  'hp': '+6281234567890',
  'tautan_tel': 'tel:+6281234567890',
  'tautan_wa': 'https://wa.me/6281234567890',
  'isi': 'Lubang besar di depan balai, membahayakan pengendara.',
  'status': status,
  'status_label': status == 'diproses' ? 'Diproses' : 'Baru',
  'catatan_internal': null,
  'foto_url': '/api/v1/pengaduan/3/foto',
  'updated_at': '2026-12-10T08:00:00+07:00',
  'status_pilihan': [
    {'nilai': 'baru', 'label': 'Baru'},
    {'nilai': 'diproses', 'label': 'Diproses'},
    {'nilai': 'selesai', 'label': 'Selesai'},
  ],
};

Map<String, dynamic> barisAset({
  bool dipinjam = false,
  bool terlambat = false,
  String status = 'aktif',
}) => {
  'id': 5,
  'kode': 'INV-005',
  'nama': 'Kursi plastik',
  'kategori': 'peralatan_mesin',
  'kategori_label': 'Peralatan dan Mesin',
  'pencatatan': 'massal',
  'pencatatan_label': 'Massal',
  'jumlah': 100,
  'satuan': 'buah',
  'kondisi': 'baik',
  'kondisi_label': 'Baik',
  'lokasi': 'Balai Desa',
  'status': status,
  'status_label': status == 'dihapuskan' ? 'Dihapuskan' : 'Aktif',
  'dipinjam': dipinjam,
  'jumlah_dipinjam': dipinjam ? 20 : 0,
  'jumlah_tersedia': dipinjam ? 80 : 100,
  'peminjam_aktif': dipinjam ? ['Budi Santoso'] : <String>[],
  'pinjam_terlambat': terlambat,
  'ada_foto': false,
  'foto_url': null,
};

Map<String, dynamic> peminjaman({bool kembali = false}) => {
  'id': 9,
  'nama_peminjam': 'Budi Santoso',
  'nomor_hp': '081234567890',
  'jumlah': 20,
  'tanggal_pinjam': '2026-12-01',
  'tanggal_rencana_kembali': '2026-12-05',
  'tanggal_kembali': kembali ? '2026-12-11' : null,
  'kondisi_kembali': kembali ? 'baik' : null,
  'kondisi_kembali_label': kembali ? 'Baik' : null,
  'keperluan': 'hajatan warga',
  'catatan_kembali': null,
  'masih_dipinjam': !kembali,
  'terlambat': !kembali,
};

Map<String, dynamic> detailAset({
  bool dipinjam = false,
  bool kembali = false,
  String status = 'aktif',
}) => {
  ...barisAset(
    dipinjam: dipinjam,
    terlambat: dipinjam && !kembali,
    status: status,
  ),
  'nilai_perolehan': 45000,
  'penanggung_jawab': 'Kaur Umum',
  'tahun_perolehan': 2024,
  'sumber_perolehan': 'APBDes',
  'keterangan': null,
  'alasan_penghapusan': status == 'dihapuskan' ? 'Rusak berat' : null,
  'tanggal_penghapusan': status == 'dihapuskan' ? '2026-12-01' : null,
  'peminjaman': dipinjam || kembali ? [peminjaman(kembali: kembali)] : [],
  'kategori_pilihan': [
    for (final k in kategoriAset) {'nilai': k.nilai, 'label': k.label},
  ],
  'pencatatan_pilihan': [
    {'nilai': 'satuan', 'label': 'Satuan'},
    {'nilai': 'massal', 'label': 'Massal'},
  ],
  'kondisi_pilihan': [
    for (final k in kondisiAset) {'nilai': k.nilai, 'label': k.label},
  ],
};

/// Handler mock pengaduan + inventaris; [catat] merekam permintaan.
Future<http.Response> Function(http.Request) handlerLayanan(
  List<http.Request> catat, {
  bool asetDihapuskan = false,
}) {
  var sudahKonfirmasi = false;
  var dipinjam = false;
  var kembali = false;
  return (req) async {
    catat.add(req);
    final path = req.url.path;
    // Pengaduan
    if (path.endsWith('/pengaduan/cetak')) {
      return http.Response.bytes(
        utf8.encode('%PDF-1.4 palsu'),
        200,
        headers: {
          'content-type': 'application/pdf',
          'content-disposition':
              'attachment; filename="daftar-pengaduan-20261211.pdf"',
        },
      );
    }
    if (path.endsWith('/pengaduan') && req.method == 'GET') {
      return json({
        'data': [barisPengaduan()],
        'meta': {
          'halaman': 1,
          'per_halaman': 20,
          'total': 1,
          'halaman_terakhir': 1,
        },
      });
    }
    if (path.endsWith('/pengaduan/3') && req.method == 'GET') {
      return json({'data': detailPengaduan()});
    }
    if (path.endsWith('/pengaduan/3') && req.method == 'PUT') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      return json({
        'data': detailPengaduan(status: body['status'] as String),
        'pesan': 'Pengaduan berhasil diperbarui.',
      });
    }
    if (path.endsWith('/pengaduan/3') && req.method == 'DELETE') {
      return json({'data': null, 'pesan': 'Pengaduan berhasil dihapus.'});
    }
    // Inventaris
    if (path.endsWith('/inventaris') && req.method == 'GET') {
      return json({
        'data': [
          barisAset(dipinjam: dipinjam, terlambat: dipinjam && !kembali),
        ],
        'meta': {
          'halaman': 1,
          'per_halaman': 20,
          'total': 1,
          'halaman_terakhir': 1,
        },
      });
    }
    if (path.contains('/inventaris/kode/')) {
      final kode = Uri.decodeComponent(path.split('/').last);
      if (kode.toUpperCase() == 'INV-005' || kode == '5') {
        return json({'data': detailAset(dipinjam: dipinjam, kembali: kembali)});
      }
      return json({
        'pesan':
            'Kode label tidak dikenal. Periksa labelnya atau cari aset '
            'dari daftar.',
        'kode': 'kode_label_tidak_dikenal',
      }, 404);
    }
    if (path.endsWith('/inventaris/5') && req.method == 'GET') {
      return json({
        'data': detailAset(
          dipinjam: dipinjam,
          kembali: kembali,
          status: asetDihapuskan ? 'dihapuskan' : 'aktif',
        ),
      });
    }
    if (path.endsWith('/inventaris/5') && req.method == 'POST') {
      // Ubah multipart _method=PUT: massal menjadi satuan ditolak 409.
      return json({
        'pesan':
            'Aset massal berjumlah lebih dari 1 tidak bisa diubah '
            'menjadi satuan.',
        'kode': 'massal_tidak_bisa_satuan',
        'errors': {
          'pencatatan': [
            'Aset massal berjumlah lebih dari 1 tidak bisa diubah '
                'menjadi satuan.',
          ],
        },
      }, 409);
    }
    if (path.endsWith('/inventaris/5/pinjamkan')) {
      dipinjam = true;
      return json({
        'data': detailAset(dipinjam: true),
        'pesan': 'Aset INV-005 dipinjamkan ke Budi Santoso.',
      });
    }
    if (path.endsWith('/inventaris/5/peminjaman/9/kembalikan')) {
      kembali = true;
      return json({
        'data': detailAset(dipinjam: false, kembali: true),
        'pesan': 'Pengembalian aset INV-005 berhasil dicatat.',
      });
    }
    if (path.endsWith('/auth/konfirmasi-sandi')) {
      sudahKonfirmasi = true;
      return json({'data': null, 'pesan': 'Konfirmasi diterima.'});
    }
    if (path.endsWith('/inventaris/5') && req.method == 'DELETE') {
      if (!sudahKonfirmasi) {
        return json({
          'pesan': 'Konfirmasi kata sandi dibutuhkan untuk aksi ini.',
          'kode': 'konfirmasi_sandi_dibutuhkan',
        }, 428);
      }
      return json({'data': null, 'pesan': 'Aset berhasil dihapus permanen.'});
    }
    return json({'pesan': 'tidak dikenal', 'kode': 'x'}, 404);
  };
}

KeadaanApp keadaanContoh(
  Future<http.Response> Function(http.Request) handler, {
  List<String> izin = izinPenuh,
}) {
  final k = KeadaanApp(PenyimpananMemori())
    ..alamatDesa = 'https://awandesa.biz.id'
    ..identitas = const IdentitasDesa(namaDesa: 'Durian')
    ..sesi = SesiAkun(
      profil: const ProfilAkun(id: 1, nama: 'Andrew Putra', username: 'andrew'),
      izin: izin,
      identitas: const IdentitasDesa(namaDesa: 'Durian'),
    );
  k.apiPengganti = KlienApi(
    alamatDasar: 'https://awandesa.biz.id',
    token: 'token-tes',
    klien: MockClient(handler),
  );
  return k;
}

Widget bungkus(Widget anak, {bool gelap = false}) => MaterialApp(
  theme: temaAwanDesa(Brightness.light),
  darkTheme: temaAwanDesa(Brightness.dark),
  themeMode: gelap ? ThemeMode.dark : ThemeMode.light,
  home: anak,
);

Future<void> gulirKe(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3.0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  test('model: nilai massal per unit, satuan terkunci kategori', () {
    final d = DetailAset(detailAset());
    expect(d.nilaiTampil, 'Rp45.000 per buah');
    expect(asetSatuan('tanah', 'massal'), isTrue);
    expect(asetSatuan('peralatan_mesin', 'massal'), isFalse);
    expect(asetSatuan('peralatan_mesin', 'satuan'), isTrue);
  });

  test('api scan kode: dikenal dan tak dikenal pesan jelas', () async {
    final k = keadaanContoh(handlerLayanan([]));
    final aset = await k.api.asetDariKode('inv-005');
    expect(aset.kode, 'INV-005');
    await expectLater(
      k.api.asetDariKode('TIDAK-ADA'),
      throwsA(
        isA<GalatApi>()
            .having((e) => e.kode, 'kode', 'kode_label_tidak_dikenal')
            .having((e) => e.pesan, 'pesan', contains('tidak dikenal')),
      ),
    );
  });

  testWidgets('pengaduan: daftar tanpa HP/isi, detail, ubah status', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarPengaduan(keadaan: keadaanContoh(handlerLayanan(catat)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jalan berlubang di Krajan'), findsOneWidget);
    expect(find.textContaining('Sari Wulandari'), findsOneWidget);
    expect(find.text('Baru'), findsWidgets);
    // HP dan isi tidak boleh tampil di daftar.
    expect(find.textContaining('6281234567890'), findsNothing);
    expect(find.textContaining('Lubang besar'), findsNothing);
    // Tidak ada tombol buat pengaduan.
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.text('Jalan berlubang di Krajan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lubang besar'), findsOneWidget);
    expect(find.text('+6281234567890'), findsOneWidget);
    await gulirKe(tester, find.text('Telepon'));
    expect(find.text('WhatsApp'), findsOneWidget);

    await gulirKe(tester, find.text('Simpan tindak lanjut'));
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diproses').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Catatan tindak lanjut (internal)'),
      'Sudah diteruskan ke Kaur Pembangunan.',
    );
    await tester.tap(find.text('Simpan tindak lanjut'));
    await tester.pumpAndSettle();
    final put = catat.lastWhere((r) => r.method == 'PUT');
    final body = jsonDecode(put.body) as Map<String, dynamic>;
    expect(body['status'], 'diproses');
    expect(body['catatan_internal'], contains('Kaur Pembangunan'));
    expect(find.text('Pengaduan berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('pengaduan: hapus spam konfirmasi', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarPengaduan(keadaan: keadaanContoh(handlerLayanan(catat)))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jalan berlubang di Krajan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus spam'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pengaduan ini?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(catat.any((r) => r.method == 'DELETE'), isTrue);
    expect(find.text('Pengaduan berhasil dihapus.'), findsOneWidget);
  });

  testWidgets('inventaris: daftar, detail, nilai tidak ditebalkan', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarInventaris(keadaan: keadaanContoh(handlerLayanan(catat)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kursi plastik'), findsOneWidget);
    expect(find.textContaining('INV-005'), findsOneWidget);
    expect(find.textContaining('1 aset'), findsOneWidget);

    await tester.tap(find.text('Kursi plastik'));
    await tester.pumpAndSettle();
    expect(find.text('Tersedia'), findsOneWidget);
    await gulirKe(tester, find.text('Rp45.000 per buah'));
    final nilai = tester.widget<Text>(find.text('Rp45.000 per buah'));
    expect(nilai.style?.fontWeight, isNot(FontWeight.w700));
    expect(nilai.style?.fontWeight, isNot(FontWeight.w800));
  });

  testWidgets('inventaris: ketik kode tak dikenal pesan jelas', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarInventaris(keadaan: keadaanContoh(handlerLayanan(catat)))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ketik kode aset'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Kode inventaris'),
      'TIDAK-ADA',
    );
    await tester.tap(find.text('Cari aset'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kode label tidak dikenal'), findsOneWidget);
  });

  testWidgets('inventaris: pinjam lalu kembali tercatat', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarDetailAset(
          keadaan: keadaanContoh(handlerLayanan(catat)),
          asetId: 5,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await gulirKe(tester, find.text('Pinjamkan aset'));
    await tester.tap(find.text('Pinjamkan aset'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama peminjam'),
      'Budi Santoso',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Jumlah dipinjam (buah)'),
      '20',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Keperluan'),
      'hajatan warga',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Pinjamkan'));
    await tester.pumpAndSettle();
    final pinjam = catat.lastWhere((r) => r.url.path.endsWith('/pinjamkan'));
    final bodyPinjam = jsonDecode(pinjam.body) as Map<String, dynamic>;
    expect(bodyPinjam['nama_peminjam'], 'Budi Santoso');
    expect(bodyPinjam['jumlah'], 20);
    expect(find.text('Aset dipinjamkan ke Budi Santoso.'), findsOneWidget);

    await gulirKe(tester, find.text('Catat kembali'));
    await tester.tap(find.text('Catat kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Catat kembali'));
    await tester.pumpAndSettle();
    expect(
      catat.any((r) => r.url.path.endsWith('/peminjaman/9/kembalikan')),
      isTrue,
    );
    expect(find.text('Sudah kembali'), findsOneWidget);
  });

  testWidgets('inventaris: massal ke satuan galat server 409 tampil', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarDetailAset(
          keadaan: keadaanContoh(handlerLayanan(catat)),
          asetId: 5,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah aset'));
    await tester.pumpAndSettle();
    // Jumlah massal bebas diubah; ganti pencatatan jadi satuan.
    await tester.tap(
      find.widgetWithText(
        DropdownButtonFormField<String?>,
        'Massal (barang semerk sejenis)',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Satuan (satu data satu barang)').last);
    await tester.pumpAndSettle();
    await gulirKe(tester, find.text('Simpan aset'));
    await tester.tap(find.text('Simpan aset'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('tidak bisa diubah menjadi satuan'),
      findsWidgets,
    );
  });

  testWidgets('inventaris: hapus permanen 428 konfirmasi sandi', (
    tester,
  ) async {
    final catat = <http.Request>[];
    final keadaan = keadaanContoh(handlerLayanan(catat, asetDihapuskan: true));
    await tester.pumpWidget(
      bungkus(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        LayarDetailAset(keadaan: keadaan, asetId: 5),
                  ),
                ),
                child: const Text('Buka aset'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka aset'));
    await tester.pumpAndSettle();
    expect(find.text('Dihapuskan'), findsWidgets);
    await gulirKe(tester, find.text('Hapus permanen'));
    await tester.tap(find.text('Hapus permanen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus permanen'));
    await tester.pumpAndSettle();
    // Server menjawab 428 → dialog konfirmasi sandi pola F2.
    expect(find.text('Konfirmasi kata sandi'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Kata sandi'),
      'sandi-tes',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Konfirmasi'));
    await tester.pumpAndSettle();
    expect(
      catat.where((r) => r.method == 'DELETE').length,
      2,
      reason: 'DELETE pertama 428, diulang sesudah konfirmasi',
    );
    expect(
      catat.any((r) => r.url.path.endsWith('/auth/konfirmasi-sandi')),
      isTrue,
    );
    expect(find.text('Buka aset'), findsOneWidget);
    expect(find.text('Aset berhasil dihapus permanen.'), findsOneWidget);
  });

  testWidgets('tombol sesuai izin: lihat saja tanpa aksi tulis', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarInventaris(
          keadaan: keadaanContoh(
            handlerLayanan(catat),
            izin: const ['inventaris.lihat'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.tap(find.text('Kursi plastik'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Ubah aset'), findsNothing);
    await gulirKe(tester, find.text('Riwayat peminjaman'));
    expect(find.text('Pinjamkan aset'), findsNothing);
    expect(find.text('Hapuskan aset'), findsNothing);
  });

  testWidgets('golden daftar pengaduan', (tester) async {
    await tester.pumpWidget(
      bungkus(LayarPengaduan(keadaan: keadaanContoh(handlerLayanan([])))),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarPengaduan),
      matchesGoldenFile('goldens/pengaduan.png'),
    );
  });

  testWidgets('golden daftar inventaris gelap', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarInventaris(keadaan: keadaanContoh(handlerLayanan([]))),
        gelap: true,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarInventaris),
      matchesGoldenFile('goldens/inventaris-gelap.png'),
    );
  });
}
