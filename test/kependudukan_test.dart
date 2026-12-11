import 'dart:convert';
import 'dart:io';

import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/keluarga.dart';
import 'package:awandesa_android/layar/penduduk.dart';
import 'package:awandesa_android/layar/penduduk_detail.dart';
import 'package:awandesa_android/layar/penduduk_formulir.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const izinPenuh = [
  'penduduk.lihat',
  'penduduk.tambah',
  'penduduk.ubah',
  'penduduk.hapus',
  'penduduk.ekspor',
  'keluarga.lihat',
  'keluarga.tambah',
  'keluarga.ubah',
  'keluarga.hapus',
];

Map<String, dynamic> barisPenduduk() => {
  'id': 1,
  'nama': 'Budi Santoso',
  'nik_masked': '3402••••••••0001',
  'jenis_kelamin': 'L',
  'tanggal_lahir': '1990-05-17',
  'hubungan_keluarga': 'Kepala Keluarga',
  'status_domisili': 'Tetap',
  'status_aktif': 'aktif',
  'domisili_luar': false,
  'dusun': 'Krajan',
  'rw': '001',
  'rt': '002',
  'versi': 3,
  'ada_foto': false,
};

Map<String, dynamic> detailPenduduk() => {
  ...barisPenduduk(),
  'nik': '3402121705900001',
  'tempat_lahir': 'Klaten',
  'agama': 'Islam',
  'pendidikan': 'SLTA/Sederajat',
  'pekerjaan': 'Petani/Pekebun',
  'status_perkawinan': 'Kawin',
  'golongan_darah': null,
  'disabilitas': null,
  'nomor_kk': '3402120101200001',
  'nomor_kk_masked': '3402••••••••0001',
  'keluarga_id': 1,
  'keluarga_terpilih': {
    'id': 1,
    'nomor_kk_masked': '3402••••••••0001',
    'kepala': 'Budi Santoso',
    'alamat': 'Jl. Merdeka 1',
    'dusun_id': 1,
    'rw_id': 1,
    'rt_id': 1,
    'dusun': 'Krajan',
    'rw': '001',
    'rt': '002',
    'domisili_luar': false,
  },
  'alamat': 'Jl. Merdeka 1',
  'punya_ktp': true,
  'punya_kk': true,
  'nama_ayah': 'Slamet',
  'nama_ibu': 'Sri',
  'telepon': '081234567890',
  'foto_url': null,
  'agama_id': 1,
  'pendidikan_id': 1,
  'pekerjaan_id': 1,
  'status_perkawinan_id': 1,
  'hubungan_keluarga_id': 1,
  'status_domisili_id': 1,
  'golongan_darah_id': null,
  'disabilitas_id': null,
  'dusun_id': 1,
  'rw_id': 1,
  'rt_id': 1,
};

http.Response json(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response daftar(List<Object> items, {int total = 1}) => json({
  'data': items,
  'meta': {
    'halaman': 1,
    'per_halaman': 25,
    'total': total,
    'halaman_terakhir': 1,
  },
});

/// Handler bawaan: pilihan, wilayah, daftar/detail penduduk+keluarga.
Future<http.Response> handlerBawaan(http.Request req) async {
  final path = req.url.path;
  if (path.endsWith('/pilihan/kategori')) {
    return json({
      'data': {
        for (final j in [
          'agama',
          'pendidikan',
          'pekerjaan',
          'status_perkawinan',
          'hubungan_keluarga',
          'status_domisili',
          'golongan_darah',
          'disabilitas',
        ])
          j: [
            {'id': 1, 'nama': 'Pilihan $j'},
          ],
      },
    });
  }
  if (path.endsWith('/wilayah')) {
    return json({
      'data': [
        {
          'id': 1,
          'nama': 'Krajan',
          'rw': [
            {
              'id': 1,
              'dusun_id': 1,
              'nama': '001',
              'rt': [
                {'id': 1, 'rw_id': 1, 'nama': '002'},
              ],
            },
          ],
        },
      ],
    });
  }
  if (path.endsWith('/penduduk/1/peristiwa')) {
    return json({
      'data': {
        'penduduk': {
          'id': 1,
          'nama': 'Budi Santoso',
          'status_aktif': 'aktif',
          'tanggal_lahir': '1990-05-17',
          'keluarga_id': 1,
          'versi': 3,
        },
        'riwayat': [
          {
            'id': 9,
            'jenis': 'lahir',
            'label': 'Kelahiran',
            'tanggal': '1990-05-17',
            'keterangan': null,
            'data': null,
            'keluarga_id': 1,
            'dicatat_oleh': 'Andrew Putra',
            'alasan_koreksi': null,
            'dibatalkan': false,
            'versi': 1,
          },
        ],
        'sudah_lahir': true,
        'adalah_kepala': true,
        'calon_pengganti': [],
      },
    });
  }
  if (path.endsWith('/penduduk/1')) return json({'data': detailPenduduk()});
  if (path.endsWith('/penduduk')) return daftar([barisPenduduk()]);
  if (path.endsWith('/keluarga/1')) {
    return json({
      'data': {
        'id': 1,
        'nomor_kk_masked': '3402••••••••0001',
        'nomor_kk': '3402120101200001',
        'kepala': 'Budi Santoso',
        'kepala_keluarga_id': 1,
        'alamat': 'Jl. Merdeka 1',
        'jumlah_anggota': 2,
        'domisili_luar': false,
        'dusun': 'Krajan',
        'rw': '001',
        'rt': '002',
        'dusun_id': 1,
        'rw_id': 1,
        'rt_id': 1,
        'tanpa_kepala_sejak': null,
        'versi': 2,
        'anggota_ids': [1, 2],
        'anggota': [
          {
            'id': 1,
            'nama': 'Budi Santoso',
            'nik_masked': '3402••••••••0001',
            'hubungan_keluarga': 'Kepala Keluarga',
            'status_aktif': 'aktif',
            'kepala': true,
          },
          {
            'id': 2,
            'nama': 'Ani Santoso',
            'nik_masked': '3402••••••••0002',
            'hubungan_keluarga': 'Istri',
            'status_aktif': 'aktif',
            'kepala': false,
          },
        ],
      },
    });
  }
  if (path.endsWith('/keluarga')) {
    return daftar([
      {
        'id': 1,
        'nomor_kk_masked': '3402••••••••0001',
        'kepala': 'Budi Santoso',
        'alamat': 'Jl. Merdeka 1',
        'jumlah_anggota': 2,
        'domisili_luar': false,
        'dusun': 'Krajan',
        'rw': '001',
        'rt': '002',
        'dusun_id': 1,
        'rw_id': 1,
        'rt_id': 1,
        'tanpa_kepala_sejak': null,
        'versi': 2,
      },
    ]);
  }
  return json({'pesan': 'tidak dikenal', 'kode': 'x'}, 404);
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

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3.0;
    // path_provider → folder sementara untuk unduhan tes.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  testWidgets('daftar penduduk tersamar, tombol sesuai izin', (tester) async {
    await tester.pumpWidget(
      bungkus(LayarPenduduk(keadaan: keadaanContoh(handlerBawaan))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.textContaining('3402••••••••0001'), findsOneWidget);
    expect(find.textContaining('3402121705900001'), findsNothing);
    expect(find.text('Tambah'), findsOneWidget);
    expect(find.byTooltip('Ekspor CSV'), findsOneWidget);
  });

  testWidgets('tanpa izin tambah/ekspor tombol tidak tampil', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarPenduduk(
          keadaan: keadaanContoh(handlerBawaan, izin: ['penduduk.lihat']),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tambah'), findsNothing);
    expect(find.byTooltip('Ekspor CSV'), findsNothing);
  });

  testWidgets('cari NIK lengkap lewat POST body, hasil tersamar', (
    tester,
  ) async {
    String? bodyCari;
    await tester.pumpWidget(
      bungkus(
        LayarPenduduk(
          keadaan: keadaanContoh((req) async {
            if (req.url.path.endsWith('/penduduk/cari')) {
              bodyCari = req.body;
              expect(req.url.query, isNot(contains('3402121705900001')));
              return daftar([barisPenduduk()]);
            }
            return handlerBawaan(req);
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '3402121705900001');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(bodyCari, contains('3402121705900001'));
    expect(find.textContaining('3402••••••••0001'), findsOneWidget);
  });

  testWidgets('detail penduduk NIK utuh + riwayat peristiwa', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarDetailPenduduk(
          keadaan: keadaanContoh(handlerBawaan),
          pendudukId: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3402121705900001'), findsOneWidget);
    expect(find.text('3402120101200001'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kelahiran'), 300);
    expect(find.text('Kelahiran'), findsOneWidget);
  });

  testWidgets('formulir: galat server tampil di kolom NIK', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarFormulirPenduduk(
          keadaan: keadaanContoh((req) async {
            if (req.method == 'POST' && req.url.path.endsWith('/penduduk')) {
              return json({
                'pesan': 'Data tidak valid.',
                'kode': 'validasi',
                'errors': {
                  'nik': ['NIK tersebut sudah terdaftar pada penduduk lain.'],
                },
              }, 422);
            }
            return handlerBawaan(req);
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'NIK'),
      '3402121705900001',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama lengkap'),
      'Budi Santoso',
    );
    await tester.tap(find.text('Laki-laki'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tempat lahir'),
      'Klaten',
    );
    await tester.tap(find.text('Pilih tanggal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    // Pilih wilayah + kategori wajib lewat dropdown tiap label.
    for (final (label, pilihan) in [
      ('Dusun', 'Krajan'),
      ('RW', 'RW 001'),
      ('RT', 'RT 002'),
      ('Agama', 'Pilihan agama'),
      ('Pendidikan', 'Pilihan pendidikan'),
      ('Pekerjaan', 'Pilihan pekerjaan'),
      ('Status perkawinan', 'Pilihan status_perkawinan'),
      ('Hubungan keluarga', 'Pilihan hubungan_keluarga'),
      ('Status domisili', 'Pilihan status_domisili'),
    ]) {
      final dropdown = find.widgetWithText(
        DropdownButtonFormField<int?>,
        label,
      );
      await tester.scrollUntilVisible(
        dropdown.first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(dropdown.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(pilihan).last);
      await tester.pumpAndSettle();
    }
    final simpan = find.widgetWithText(FilledButton, 'Tambah penduduk');
    await tester.ensureVisible(simpan);
    await tester.pumpAndSettle();
    await tester.tap(simpan);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    // Galat tampil di kolom NIK di atas; gulir kembali ke atas.
    await tester.drag(find.byType(ListView), const Offset(0, 2400));
    await tester.pumpAndSettle();
    expect(
      find.text('NIK tersebut sudah terdaftar pada penduduk lain.'),
      findsOneWidget,
    );
  });

  testWidgets('ekspor 428 → konfirmasi sandi → ulangi berhasil', (
    tester,
  ) async {
    var eksporDicoba = 0;
    var konfirmasiDicoba = 0;
    await tester.pumpWidget(
      bungkus(
        LayarPenduduk(
          keadaan: keadaanContoh((req) async {
            if (req.url.path.endsWith('/penduduk/ekspor')) {
              eksporDicoba++;
              if (eksporDicoba == 1) {
                return json({
                  'pesan': 'Konfirmasi kata sandi dibutuhkan.',
                  'kode': 'konfirmasi_sandi_dibutuhkan',
                }, 428);
              }
              return http.Response(
                'nama,nik\nBudi,3402\n',
                200,
                headers: {
                  'content-type': 'text/csv',
                  'content-disposition': 'attachment; filename="penduduk.csv"',
                },
              );
            }
            if (req.url.path.endsWith('/auth/konfirmasi-sandi')) {
              konfirmasiDicoba++;
              expect(jsonDecode(req.body)['password'], 'sandi-tes');
              return json({
                'data': {
                  'konfirmasi_sandi_sampai': '2026-12-11T17:15:00+07:00',
                },
                'pesan': 'Kata sandi terkonfirmasi.',
              });
            }
            return handlerBawaan(req);
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ekspor CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi kata sandi'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Kata sandi'),
      'sandi-tes',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Konfirmasi'));
    await tester.pumpAndSettle();
    expect(konfirmasiDicoba, 1);
    expect(eksporDicoba, 2);
    // Simpan berkas memakai IO nyata; beri waktu di luar fake-async.
    for (
      var i = 0;
      i < 10 && find.text('penduduk.csv').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('penduduk.csv'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    expect(find.text('Buka'), findsOneWidget);
  });

  testWidgets('detail keluarga: kepala anggota pertama, KK utuh', (
    tester,
  ) async {
    await tester.pumpWidget(
      bungkus(
        LayarDetailKeluarga(
          keadaan: keadaanContoh(handlerBawaan),
          keluargaId: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3402120101200001'), findsOneWidget);
    final posisiKepala = tester.getTopLeft(find.text('Budi Santoso').last).dy;
    final posisiIstri = tester.getTopLeft(find.text('Ani Santoso')).dy;
    expect(posisiKepala, lessThan(posisiIstri));
    expect(find.textContaining('Kepala keluarga'), findsWidgets);
  });

  testWidgets('golden daftar penduduk', (tester) async {
    await tester.pumpWidget(
      bungkus(LayarPenduduk(keadaan: keadaanContoh(handlerBawaan))),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarPenduduk),
      matchesGoldenFile('goldens/penduduk.png'),
    );
  });

  testWidgets('golden detail penduduk gelap', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarDetailPenduduk(
          keadaan: keadaanContoh(handlerBawaan),
          pendudukId: 1,
        ),
        gelap: true,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarDetailPenduduk),
      matchesGoldenFile('goldens/penduduk-detail-gelap.png'),
    );
  });
}
