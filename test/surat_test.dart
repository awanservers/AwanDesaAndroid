import 'dart:convert';
import 'dart:io';

import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/lembar_surat.dart';
import 'package:awandesa_android/layar/surat.dart';
import 'package:awandesa_android/layar/surat_detail.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const izinPenuh = [
  'surat.lihat',
  'surat.tambah',
  'surat.ubah',
  'surat.ekspor',
  'penduduk.lihat',
];

http.Response json(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> kop() => {
  'nama_desa': 'Durian',
  'kecamatan': 'Prambanan',
  'kabupaten': 'Klaten',
  'provinsi': 'Jawa Tengah',
  'alamat': 'Jl. Balai Desa No. 1',
  'telepon': '0272-123456',
  'email': null,
  'website': null,
  'kode_pos': '57454',
  'logo_url': null,
};

String isiHtml({String tambahan = ''}) =>
    '<p>Yang bertanda tangan di bawah ini, Kepala Desa Durian, '
    'Kecamatan Prambanan, Kabupaten Klaten menerangkan bahwa:</p>'
    '<table class="tabel-identitas"><tbody>'
    '<tr><th scope="row">Nama</th><td>:</td><td>Budi Santoso</td></tr>'
    '<tr><th scope="row">NIK</th><td>:</td>'
    '<td>3402••••••••0001</td></tr>'
    '<tr><th scope="row">Alamat</th><td>:</td>'
    '<td>Jl. Merdeka 1, Krajan</td></tr>'
    '</tbody></table>'
    '$tambahan'
    '<p>Surat keterangan ini dibuat untuk keperluan mengurus KTP.</p>'
    '<p>Demikian surat keterangan ini dibuat untuk dipergunakan '
    'sebagaimana mestinya.</p>';

Map<String, dynamic> detail({bool dibatalkan = false}) => {
  'id': 7,
  'nomor_lengkap': '470/003/Ds-Durian/XII/2026',
  'jenis_nama': 'Surat Keterangan Tidak Mampu (SKTM)',
  'kode_klasifikasi': '470',
  'nama_warga': 'Budi Santoso',
  'sumber_manual': false,
  'keperluan': 'mengurus KTP',
  'isian_tambahan': [
    {
      'kunci': 'penghasilan_per_bulan',
      'label': 'Penghasilan per bulan (Rp)',
      'nilai': '1500000',
    },
  ],
  'kop': kop(),
  'isi_html': isiHtml(tambahan: '<p>Penghasilan per bulan: Rp1.500.000</p>'),
  'tanggal_label': '11 Desember 2026',
  'penandatangan': {
    'nama': 'Andrew Putra',
    'jabatan': 'Kepala Desa',
    'keterangan': null,
    'mode': 'kepala',
  },
  'penerbit_nama': 'Andrew Putra',
  'status': dibatalkan ? 'dibatalkan' : 'terbit',
  'alasan_batal': dibatalkan ? 'Salah nama warga' : null,
  'dibatalkan_label': dibatalkan ? '11 Desember 2026' : null,
};

/// Handler mock surat; [catat] merekam permintaan untuk asersi.
Future<http.Response> Function(http.Request) handlerSurat(
  List<http.Request> catat, {
  bool galatKeperluan = false,
}) {
  return (req) async {
    catat.add(req);
    final path = req.url.path;
    if (path.endsWith('/surat/formulir')) {
      return json({
        'data': {
          'jenis': [
            {
              'id': 2,
              'kunci_baku': 'sktm',
              'nama': 'Surat Keterangan Tidak Mampu (SKTM)',
              'kode_klasifikasi': '470',
              'izinkan_nonaktif': false,
              'field_tambahan': [
                {
                  'kunci': 'penghasilan_per_bulan',
                  'label': 'Penghasilan per bulan (Rp)',
                  'tipe': 'angka',
                  'wajib': false,
                },
              ],
            },
            {
              'id': 6,
              'kunci_baku': 'pengantar_pindah',
              'nama': 'Surat Pengantar Pindah',
              'kode_klasifikasi': '474',
              'izinkan_nonaktif': false,
              'field_tambahan': [
                {
                  'kunci': 'alamat_tujuan',
                  'label': 'Alamat tujuan pindah',
                  'tipe': 'teks',
                  'wajib': true,
                },
                {
                  'kunci': 'alasan_pindah',
                  'label': 'Alasan pindah',
                  'tipe': 'teks',
                  'wajib': true,
                },
                {
                  'kunci': 'jumlah_pengikut',
                  'label': 'Jumlah pengikut',
                  'tipe': 'angka',
                  'wajib': false,
                },
              ],
            },
          ],
          'perangkat': [
            {'id': 1, 'nama': 'Andrew Putra', 'jabatan': 'Kepala Desa'},
            {'id': 2, 'nama': 'Sari Sekretaris', 'jabatan': 'Sekretaris Desa'},
          ],
          'penandatangan': {
            'kepala_nama': 'Andrew Putra',
            'kepala_masa_lewat': false,
            'kepala_selesai': null,
            'sekdes_nama': 'Sari Sekretaris',
            'sekdes_masa_lewat': false,
            'sekdes_selesai': null,
          },
          'kop': kop(),
          'pola_nomor': '{kode}/{nomor}/Ds-{desa}/{bulan_romawi}/{tahun}',
          'tanggal_hari_ini': '2026-12-11',
          'tanggal_label': '11 Desember 2026',
          'boleh_kelola_jenis': true,
          'boleh_lihat_surat': true,
          'boleh_lihat_penduduk': true,
        },
      });
    }
    if (path.endsWith('/surat/cari-penduduk')) {
      return json({
        'data': [
          {
            'id': 1,
            'nama': 'Budi Santoso',
            'nik_masked': '3402••••••••0001',
            'status_aktif': 'aktif',
          },
        ],
      });
    }
    if (path.endsWith('/surat/pratinjau')) {
      if (galatKeperluan) {
        return json({
          'pesan': 'Isian belum sah.',
          'kode': 'validasi',
          'errors': {
            'keperluan': ['Keperluan surat wajib diisi.'],
          },
        }, 422);
      }
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final isian = (body['isian_tambahan'] as Map?) ?? const {};
      final penghasilan = isian['penghasilan_per_bulan'];
      final pengikut = isian['jumlah_pengikut'];
      return json({
        'data': {
          'kop': kop(),
          'jenis': {'id': 2, 'nama': 'Surat Keterangan Tidak Mampu (SKTM)'},
          'nomor_lengkap': null,
          'tanggal_surat': '2026-12-11',
          'tanggal_label': '11 Desember 2026',
          'keperluan': body['keperluan'],
          'isi_html': isiHtml(
            tambahan: [
              if (penghasilan != null)
                '<p>Penghasilan per bulan: Rp$penghasilan</p>',
              if (pengikut != null) '<p>Jumlah pengikut: $pengikut orang</p>',
            ].join(),
          ),
          'nama_warga': 'Budi Santoso',
          'sumber_manual': body['sumber'] == 'manual',
          'penandatangan': {
            'nama': 'Andrew Putra',
            'jabatan': 'Kepala Desa',
            'keterangan': null,
            'mode': 'kepala',
          },
        },
      });
    }
    if (path.endsWith('/surat/ekspor')) {
      return http.Response(
        'nomor,jenis\n470/003,SKTM\n',
        200,
        headers: {
          'content-type': 'text/csv',
          'content-disposition': 'attachment; filename="arsip-surat.csv"',
        },
      );
    }
    if (path.endsWith('/cetak')) {
      return http.Response.bytes(
        utf8.encode('%PDF-1.4 surat'),
        200,
        headers: {
          'content-type': 'application/pdf',
          'content-disposition': 'attachment; filename="surat-470-003.pdf"',
        },
      );
    }
    if (path.endsWith('/batal')) {
      return json({
        'data': detail(dibatalkan: true),
        'pesan': 'Surat berhasil dibatalkan.',
      });
    }
    if (req.method == 'POST' && path.endsWith('/surat')) {
      return json({
        'data': {
          'id': 8,
          'nomor_lengkap': '470/004/Ds-Durian/XII/2026',
          'jenis': {'id': 2, 'nama': 'Surat Keterangan Tidak Mampu (SKTM)'},
          'nama_warga': 'Budi Santoso',
          'sumber_manual': false,
          'keperluan': 'mengurus KTP',
          'tanggal_surat': '2026-12-11',
          'tanggal_label': '11 Desember 2026',
          'penandatangan': {
            'nama': 'Andrew Putra',
            'jabatan': 'Kepala Desa',
            'keterangan': null,
            'mode': 'kepala',
          },
          'status': 'terbit',
        },
        'pesan': 'Surat berhasil diterbitkan.',
      }, 201);
    }
    if (path.endsWith('/surat/7')) {
      return json({'data': detail()});
    }
    if (path.endsWith('/surat')) {
      final status = req.url.queryParameters['status'];
      final semua = [
        {
          'id': 7,
          'nomor_lengkap': '470/003/Ds-Durian/XII/2026',
          'jenis_nama': 'Surat Keterangan Tidak Mampu (SKTM)',
          'nama_warga': 'Budi Santoso',
          'sumber_manual': false,
          'tanggal_terbit': '2026-12-11',
          'penerbit_nama': 'Andrew Putra',
          'status': 'terbit',
        },
        {
          'id': 6,
          'nomor_lengkap': '470/002/Ds-Durian/XII/2026',
          'jenis_nama': 'Surat Keterangan Domisili',
          'nama_warga': 'Siti Warga',
          'sumber_manual': true,
          'tanggal_terbit': '2026-12-10',
          'penerbit_nama': 'Andrew Putra',
          'status': 'dibatalkan',
        },
      ];
      final items = status == null
          ? semua
          : semua.where((s) => s['status'] == status).toList();
      return json({
        'data': items,
        'meta': {
          'halaman': 1,
          'per_halaman': 25,
          'total': items.length,
          'halaman_terakhir': 1,
        },
        'filter': {
          'q': '',
          'jenis_surat_id': '',
          'status': status ?? '',
          'dari': '',
          'sampai': '',
        },
        'jenis': [
          {'id': 1, 'nama': 'Surat Keterangan Domisili'},
          {'id': 2, 'nama': 'Surat Keterangan Tidak Mampu (SKTM)'},
        ],
      });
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

  test('urai isi_html: paragraf dan tabel identitas', () {
    final blok = uraiIsiSurat(isiHtml());
    expect(blok.whereType<BlokParagraf>().length, 3);
    final tabel = blok.whereType<BlokTabelIdentitas>().single;
    expect(tabel.baris.first.label, 'Nama');
    expect(tabel.baris.first.nilai, 'Budi Santoso');
  });

  testWidgets('arsip tampil, filter status, tombol sesuai izin', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarSurat(keadaan: keadaanContoh(handlerSurat(catat)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 surat di arsip'), findsOneWidget);
    expect(find.textContaining('470/003/Ds-Durian/XII/2026'), findsOneWidget);
    expect(find.textContaining('Siti Warga (belum tercatat)'), findsOneWidget);
    expect(find.text('Buat surat'), findsOneWidget);

    await tester.tap(find.byTooltip('Saring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dibatalkan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan saringan'));
    await tester.pumpAndSettle();
    expect(find.text('1 surat di arsip'), findsOneWidget);
    expect(catat.last.url.queryParameters['status'], 'dibatalkan');
  });

  testWidgets('tanpa izin tambah/ekspor tombol tidak tampil', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarSurat(
          keadaan: keadaanContoh(
            handlerSurat(catat),
            izin: const ['surat.lihat'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat surat'), findsNothing);
    expect(find.byTooltip('Ekspor arsip (CSV)'), findsNothing);
  });

  testWidgets('detail lembar snapshot lalu batal beralasan', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarDetailSurat(
          keadaan: keadaanContoh(handlerSurat(catat)),
          suratId: 7,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DESA DURIAN'), findsOneWidget);
    expect(find.text('Nomor: 470/003/Ds-Durian/XII/2026'), findsOneWidget);
    expect(
      find.textContaining('Penghasilan per bulan: Rp1.500.000'),
      findsOneWidget,
    );

    await gulirKe(tester, find.text('Batalkan surat'));
    await tester.tap(find.text('Batalkan surat'));
    await tester.pumpAndSettle();
    // Alasan kosong ditolak di dialog.
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan surat'));
    await tester.pumpAndSettle();
    expect(find.text('Alasan pembatalan wajib diisi.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Alasan pembatalan'),
      'Salah nama warga',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan surat'));
    await tester.pumpAndSettle();
    expect(find.text('DIBATALKAN'), findsOneWidget);
    final batal = catat.lastWhere((r) => r.url.path.endsWith('/batal'));
    expect(jsonDecode(batal.body)['alasan_batal'], 'Salah nama warga');
  });

  testWidgets(
    'buat SKTM: cari tersamar, field dinamis, pratinjau, terbit, cetak F4',
    (tester) async {
      final catat = <http.Request>[];
      await tester.pumpWidget(
        bungkus(LayarSurat(keadaan: keadaanContoh(handlerSurat(catat)))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat surat'));
      await tester.pumpAndSettle();

      // Cari penduduk tercatat, hasil tersamar.
      await tester.enterText(
        find.widgetWithText(TextField, 'Cari nama atau NIK lengkap'),
        'Budi',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.textContaining('NIK 3402••••••••0001'), findsOneWidget);
      await tester.tap(find.text('Budi Santoso').last);
      await tester.pumpAndSettle();

      // Field dinamis SKTM tampil, Pindah belum.
      await gulirKe(
        tester,
        find.widgetWithText(TextField, 'Penghasilan per bulan (Rp) (opsional)'),
      );
      expect(
        find.widgetWithText(TextField, 'Penghasilan per bulan (Rp) (opsional)'),
        findsOneWidget,
      );
      expect(find.textContaining('Jumlah pengikut'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'Penghasilan per bulan (Rp) (opsional)'),
        '1500000',
      );

      await gulirKe(tester, find.widgetWithText(TextField, 'Keperluan surat'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Keperluan surat'),
        'mengurus KTP',
      );
      await gulirKe(tester, find.text('Pratinjau surat'));
      await tester.tap(find.text('Pratinjau surat'));
      await tester.pumpAndSettle();

      // Lembar pratinjau: kop, belum bernomor, penghasilan tampil.
      expect(find.text('DESA DURIAN'), findsOneWidget);
      expect(find.text('Nomor: — (belum diterbitkan)'), findsOneWidget);
      expect(
        find.textContaining('Penghasilan per bulan: Rp1500000'),
        findsOneWidget,
      );
      final pratinjau = catat.lastWhere(
        (r) => r.url.path.endsWith('/surat/pratinjau'),
      );
      final bodyPratinjau = jsonDecode(pratinjau.body) as Map;
      expect(bodyPratinjau['sumber'], 'tercatat');
      expect(bodyPratinjau['penduduk_id'], 1);
      expect(
        (bodyPratinjau['isian_tambahan'] as Map)['penghasilan_per_bulan'],
        '1500000',
      );

      await gulirKe(tester, find.text('Terbitkan surat'));
      await tester.tap(find.text('Terbitkan surat'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, 2400));
      await tester.pumpAndSettle();
      expect(find.text('Nomor 470/004/Ds-Durian/XII/2026'), findsOneWidget);

      await gulirKe(tester, find.text('Cetak PDF'));
      await tester.tap(find.text('Cetak PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Kertas A4'), findsOneWidget);
      await tester.tap(find.text('Kertas F4'));
      await tester.pumpAndSettle();
      final cetak = catat.lastWhere((r) => r.url.path.endsWith('/cetak'));
      expect(cetak.url.queryParameters['kertas'], 'F4');
      // Simpan berkas memakai IO nyata; beri waktu di luar fake-async.
      for (
        var i = 0;
        i < 10 && find.text('surat-470-003.pdf').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('surat-470-003.pdf'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);
    },
  );

  testWidgets('jenis Pindah: jumlah pengikut + mode manual', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarSurat(keadaan: keadaanContoh(handlerSurat(catat)))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat surat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Surat Keterangan Tidak Mampu (SKTM)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Surat Pengantar Pindah').last);
    await tester.pumpAndSettle();
    await gulirKe(
      tester,
      find.widgetWithText(TextField, 'Alamat tujuan pindah'),
    );
    expect(
      find.widgetWithText(TextField, 'Alamat tujuan pindah'),
      findsOneWidget,
    );
    await gulirKe(
      tester,
      find.widgetWithText(TextField, 'Jumlah pengikut (opsional)'),
    );
    expect(
      find.widgetWithText(TextField, 'Jumlah pengikut (opsional)'),
      findsOneWidget,
    );

    // Kembali ke atas untuk ganti sumber.
    await tester.drag(find.byType(ListView).first, const Offset(0, 2400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum tercatat'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Nama lengkap'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'NIK (opsional)'), findsOneWidget);
  });

  testWidgets('galat server tampil per kolom', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarSurat(
          keadaan: keadaanContoh(handlerSurat(catat, galatKeperluan: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat surat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari nama atau NIK lengkap'),
      'Budi',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budi Santoso').last);
    await tester.pumpAndSettle();
    await gulirKe(tester, find.widgetWithText(TextField, 'Keperluan surat'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Keperluan surat'),
      'mengurus KTP',
    );
    await gulirKe(tester, find.text('Pratinjau surat'));
    await tester.tap(find.text('Pratinjau surat'));
    await tester.pumpAndSettle();
    // Tetap di formulir, galat keperluan dari server tampil.
    expect(find.text('Keperluan surat wajib diisi.'), findsOneWidget);
    expect(find.text('Pratinjau surat'), findsOneWidget);
  });

  testWidgets('golden arsip surat', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarSurat(keadaan: keadaanContoh(handlerSurat(catat)))),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarSurat),
      matchesGoldenFile('goldens/surat-arsip.png'),
    );
  });

  testWidgets('golden pratinjau lembar surat gelap', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        LayarDetailSurat(
          keadaan: keadaanContoh(handlerSurat(catat)),
          suratId: 7,
        ),
        gelap: true,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarDetailSurat),
      matchesGoldenFile('goldens/surat-detail-gelap.png'),
    );
  });
}
