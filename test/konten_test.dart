import 'dart:convert';

import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/api_konten.dart';
import 'package:awandesa_android/keadaan.dart';
import 'package:awandesa_android/layar/agenda.dart';
import 'package:awandesa_android/layar/artikel.dart';
import 'package:awandesa_android/layar/galeri.dart';
import 'package:awandesa_android/layar/kategori_artikel.dart';
import 'package:awandesa_android/layar/konten.dart';
import 'package:awandesa_android/layar/pengumuman.dart';
import 'package:awandesa_android/layar/perangkat.dart';
import 'package:awandesa_android/layar/sambutan.dart';
import 'package:awandesa_android/layar/statistik.dart';
import 'package:awandesa_android/model.dart';
import 'package:awandesa_android/model_konten.dart';
import 'package:awandesa_android/penyimpanan.dart';
import 'package:awandesa_android/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const izinPenuh = [
  'konten.lihat',
  'konten.tambah',
  'konten.ubah',
  'konten.hapus',
  'perangkat.lihat',
  'statistik.lihat',
];

/// Operator Website: lihat/tambah/ubah konten, tanpa hapus.
const izinOperatorWebsite = [
  'konten.lihat',
  'konten.tambah',
  'konten.ubah',
  'perangkat.lihat',
  'statistik.lihat',
];

http.Response json(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> barisArtikel({
  int id = 1,
  String judul = 'Musyawarah dusun Krajan',
  String status = 'terbit',
  bool terbitPublik = true,
}) => {
  'id': id,
  'judul': judul,
  'slug': 'artikel-$id',
  'status': status,
  'terbit_publik': terbitPublik,
  'kategori': {'id': 2, 'nama': 'Pembangunan'},
  'foto_sampul_url': null,
  'diterbitkan_pada': '11/12/2026, 09:30',
};

Map<String, dynamic> detailArtikel() => {
  ...barisArtikel(),
  'kategori_artikel_id': 2,
  'ringkasan': 'Warga Krajan bermusyawarah.',
  'isi': 'Musyawarah dibuka kepala desa.\n\nHasilnya **disepakati bersama**.',
  'diterbitkan_pada': '2026-12-11T09:30',
  'diterbitkan_pada_tampil': '11/12/2026, 09:30',
  'kategori_pilihan': [
    {'id': 2, 'nama': 'Pembangunan'},
    {'id': 3, 'nama': 'Kemasyarakatan'},
  ],
  'status_pilihan': [
    {'nilai': 'draf', 'label': 'Draf'},
    {'nilai': 'terbit', 'label': 'Terbit'},
  ],
  'izin': {'tambah': true, 'ubah': true, 'hapus': true},
};

Map<String, dynamic> kategori(int id, String nama, int jumlah) => {
  'id': id,
  'nama': nama,
  'slug': nama.toLowerCase(),
  'urutan': id,
  'jumlah_artikel': jumlah,
};

Map<String, dynamic> agenda({
  bool selesaiSebelumMulai = false,
  bool detail = false,
}) => {
  'id': 7,
  'judul': 'Posyandu balita',
  'mulai_pada': detail ? '2026-12-20T09:00' : '20/12/2026, 09:00',
  'selesai_pada': detail
      ? (selesaiSebelumMulai ? '2026-12-20T08:00' : '2026-12-20T11:00')
      : '20/12/2026, 11:00',
  if (detail) 'mulai_pada_tampil': '20/12/2026, 09:00',
  if (detail) 'selesai_pada_tampil': '20/12/2026, 11:00',
  'lokasi': 'Balai Desa',
  'keterangan': 'Timbang dan imunisasi.',
  'mendatang': true,
};

Map<String, dynamic> pengumuman({
  int id = 4,
  String statusTampil = 'kedaluwarsa',
  bool detail = false,
}) => {
  'id': id,
  'judul': 'Penyaluran bantuan beras',
  'isi': 'Warga penerima membawa KTP dan KK.',
  'mulai_tampil_pada': detail ? '2026-12-01T08:00' : '01/12/2026, 08:00',
  'berakhir_tampil_pada': detail ? '2026-12-05T16:00' : '05/12/2026, 16:00',
  if (detail) 'mulai_tampil_pada_tampil': '01/12/2026, 08:00',
  if (detail) 'berakhir_tampil_pada_tampil': '05/12/2026, 16:00',
  'status_tampil': statusTampil,
};

Map<String, dynamic> perangkat({bool masaLewat = false}) => {
  'id': masaLewat ? 9 : 1,
  'nama': masaLewat ? 'Budi Santoso' : 'Andrew Putra',
  'jabatan': masaLewat ? 'Kaur Umum' : 'Kepala Desa',
  'mulai': '2023-12-09',
  'selesai': masaLewat ? '2026-12-09' : '2029-12-09',
  'status': 'aktif',
  'masa_lewat': masaLewat,
  'masih_menjabat': !masaLewat,
  'urutan': masaLewat ? 5 : 1,
  'foto_url': null,
};

Map<String, dynamic> statistik() {
  Map<String, dynamic> baris(String label, int jumlah, double persen) => {
    'id': label,
    'label': label,
    'jumlah': jumlah,
    'persen': persen,
  };
  return {
    'tanggal_acuan': '2026-12-11',
    'total_aktif': 29,
    'laki_laki': 16,
    'perempuan': 13,
    'total_keluarga': 10,
    'keluarga_tanpa_kepala': 1,
    'jumlah_dusun': 2,
    'jumlah_rw': 4,
    'jumlah_rt': 8,
    'kategori': {
      'wilayah': [baris('Krajan', 17, 58.6), baris('Tegalrejo', 12, 41.4)],
      'jenis_kelamin': [
        baris('Laki-laki', 16, 55.2),
        baris('Perempuan', 13, 44.8),
      ],
      'umur': [baris('0-4 tahun', 3, 10.3), baris('30-34 tahun', 5, 17.2)],
      'agama': [baris('Islam', 29, 100.0)],
      'pendidikan': [baris('SMA/SMK', 12, 41.4)],
      'pekerjaan': [baris('Petani', 9, 31.0)],
      'status_perkawinan': [baris('Kawin', 18, 62.1)],
    },
    'peristiwa_bulan_ini': [
      {'kunci': 'lahir', 'jenis': 'lahir', 'label': 'Kelahiran', 'jumlah': 1},
      {
        'kunci': 'meninggal',
        'jenis': 'meninggal',
        'label': 'Kematian',
        'jumlah': 0,
      },
    ],
    'data_belum_lengkap': [
      {'kunci': 'telepon_kosong', 'label': 'Nomor telepon kosong', 'jumlah': 4},
    ],
  };
}

/// Handler mock konten + perangkat + statistik.
Future<http.Response> Function(http.Request) handlerKonten(
  List<http.Request> catat, {
  bool agendaGalatTanggal = false,
}) {
  return (req) async {
    catat.add(req);
    final path = req.url.path;
    final method = req.method;

    // Artikel
    if (path.endsWith('/konten/artikel') && method == 'GET') {
      final status = req.url.queryParameters['status'];
      final semua = [
        barisArtikel(),
        barisArtikel(
          id: 2,
          judul: 'Draf kegiatan PKK',
          status: 'draf',
          terbitPublik: false,
        ),
        barisArtikel(
          id: 3,
          judul: 'Jadwal posyandu Januari',
          status: 'terbit',
          terbitPublik: false,
        ),
      ];
      final tersaring = status == null
          ? semua
          : semua.where((a) => a['status'] == status).toList();
      return json({
        'data': tersaring,
        'meta': {
          'halaman': 1,
          'per_halaman': 20,
          'total': tersaring.length,
          'halaman_terakhir': 1,
        },
      });
    }
    if (path.endsWith('/konten/artikel/1') && method == 'GET') {
      return json({'data': detailArtikel()});
    }
    if (path.endsWith('/konten/artikel') && method == 'POST') {
      final terbit = req.body.contains('name="status"\r\n\r\nterbit');
      return json({
        'data': {
          ...detailArtikel(),
          'status': terbit ? 'terbit' : 'draf',
          'terbit_publik': terbit,
        },
        'pesan': terbit
            ? 'Artikel berhasil diterbitkan.'
            : 'Artikel disimpan sebagai draf.',
      }, 201);
    }
    if (path.endsWith('/konten/artikel/1') && method == 'POST') {
      return json({
        'data': detailArtikel(),
        'pesan': 'Artikel berhasil diperbarui.',
      });
    }
    if (path.endsWith('/konten/artikel/1') && method == 'DELETE') {
      return json({'data': null, 'pesan': 'Artikel berhasil dihapus.'});
    }

    // Kategori artikel
    if (path.endsWith('/konten/kategori') && method == 'GET') {
      return json({
        'data': {
          'kategori': [
            kategori(2, 'Pembangunan', 4),
            kategori(3, 'Kemasyarakatan', 3),
          ],
          'izin': {'tambah': true, 'ubah': true, 'hapus': true},
        },
      });
    }
    if (path.endsWith('/konten/kategori') && method == 'POST') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      return json({
        'data': kategori(8, body['nama'] as String, 0),
        'pesan': 'Kategori berhasil ditambahkan.',
      }, 201);
    }
    if (path.contains('/konten/kategori/') && method == 'PUT') {
      return json({
        'data': kategori(2, 'Pembangunan', 4),
        'pesan': 'Kategori berhasil diperbarui.',
      });
    }
    if (path.contains('/konten/kategori/') && method == 'DELETE') {
      return json({'data': null, 'pesan': 'Kategori berhasil dihapus.'});
    }

    // Galeri
    if (path.endsWith('/konten/galeri') && method == 'GET') {
      return json({
        'data': {
          'galeri': [
            {
              'id': 5,
              'foto_url': null,
              'keterangan': 'Musyawarah dusun',
              'urutan': 1,
            },
            {'id': 6, 'foto_url': null, 'keterangan': null, 'urutan': 2},
          ],
          'izin': {'tambah': true, 'ubah': true, 'hapus': true},
        },
      });
    }
    if (path.endsWith('/konten/galeri') && method == 'POST') {
      return json({
        'data': {'id': 9, 'foto_url': null, 'keterangan': 'Baru', 'urutan': 3},
        'pesan': 'Foto galeri berhasil ditambahkan.',
      }, 201);
    }
    if (path.contains('/konten/galeri/') && method == 'POST') {
      return json({
        'data': {
          'id': 5,
          'foto_url': null,
          'keterangan': 'Musyawarah dusun Krajan',
          'urutan': 1,
        },
        'pesan': 'Foto galeri berhasil diperbarui.',
      });
    }
    if (path.contains('/konten/galeri/') && method == 'DELETE') {
      return json({'data': null, 'pesan': 'Foto galeri berhasil dihapus.'});
    }

    // Agenda
    if (path.endsWith('/konten/agenda') && method == 'GET') {
      return json({
        'data': {
          'agenda': [agenda()],
          'izin': {'tambah': true, 'ubah': true, 'hapus': true},
        },
      });
    }
    if (path.endsWith('/konten/agenda/7') && method == 'GET') {
      return json({
        'data': agenda(detail: true, selesaiSebelumMulai: agendaGalatTanggal),
      });
    }
    if ((path.endsWith('/konten/agenda') && method == 'POST') ||
        (path.endsWith('/konten/agenda/7') && method == 'PUT')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final mulai = body['mulai_pada'] as String?;
      final selesai = body['selesai_pada'] as String?;
      if (mulai != null && selesai != null && selesai.compareTo(mulai) < 0) {
        return json({
          'pesan': 'Waktu selesai tidak boleh sebelum waktu mulai.',
          'kode': 'validasi',
          'errors': {
            'selesai_pada': ['Waktu selesai tidak boleh sebelum waktu mulai.'],
          },
        }, 422);
      }
      return json({
        'data': agenda(detail: true),
        'pesan': 'Agenda berhasil disimpan.',
      }, method == 'POST' ? 201 : 200);
    }
    if (path.endsWith('/konten/agenda/7') && method == 'DELETE') {
      return json({'data': null, 'pesan': 'Agenda berhasil dihapus.'});
    }

    // Pengumuman
    if (path.endsWith('/konten/pengumuman') && method == 'GET') {
      return json({
        'data': {
          'pengumuman': [
            pengumuman(),
            pengumuman(id: 5, statusTampil: 'aktif'),
            pengumuman(id: 6, statusTampil: 'belum_tampil'),
          ],
          'izin': {'tambah': true, 'ubah': true, 'hapus': true},
        },
      });
    }
    if (path.contains('/konten/pengumuman/') && method == 'GET') {
      return json({'data': pengumuman(detail: true)});
    }
    if ((path.endsWith('/konten/pengumuman') && method == 'POST') ||
        (path.contains('/konten/pengumuman/') && method == 'PUT')) {
      return json({
        'data': pengumuman(detail: true, statusTampil: 'aktif'),
        'pesan': 'Pengumuman berhasil disimpan.',
      }, method == 'POST' ? 201 : 200);
    }
    if (path.contains('/konten/pengumuman/') && method == 'DELETE') {
      return json({'data': null, 'pesan': 'Pengumuman berhasil dihapus.'});
    }

    // Sambutan
    if (path.endsWith('/konten/sambutan') && method == 'GET') {
      return json({
        'data': {
          'nama_kepala_desa': 'Andrew Putra',
          'sambutan_kepala_desa': 'Selamat datang di Desa Durian.',
          'foto_sampul_url': null,
          'izin': {'ubah': true},
        },
      });
    }
    if (path.endsWith('/konten/sambutan') && method == 'POST') {
      return json({
        'data': {
          'nama_kepala_desa': 'Andrew Putra',
          'sambutan_kepala_desa': 'Sambutan baru warga Durian.',
          'foto_sampul_url': null,
          'izin': {'ubah': true},
        },
        'pesan': 'Sambutan dan foto sampul beranda berhasil disimpan.',
      });
    }

    // Perangkat info saja
    if (path.endsWith('/perangkat') && method == 'GET') {
      return json({
        'data': [perangkat(), perangkat(masaLewat: true)],
        'meta': {
          'halaman': 1,
          'per_halaman': 20,
          'total': 2,
          'halaman_terakhir': 1,
        },
      });
    }
    if (path.endsWith('/perangkat/9') && method == 'GET') {
      return json({'data': perangkat(masaLewat: true)});
    }
    if (path.endsWith('/perangkat/1') && method == 'GET') {
      return json({'data': perangkat()});
    }

    // Statistik info saja
    if (path.endsWith('/statistik') && method == 'GET') {
      return json({'data': statistik()});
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
  });

  test('model: waktu konten tampil dan formulir pulang apa adanya', () {
    expect(
      waktuKontenTampil('11/12/2026, 19:30'),
      '11 Desember 2026, 19.30 WIB',
    );
    expect(waktuKontenTampil(null), '-');
    final t = waktuFormulirKeDateTime('2026-12-11T19:30');
    expect(dateTimeKeFormulir(t!), '2026-12-11T19:30');
    expect(
      BarisArtikel(barisArtikel(status: 'terbit', terbitPublik: false))
          .statusLabel,
      'Terjadwal',
    );
  });

  testWidgets('konten bertab: enam tab tampil, artikel termuat dulu', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarKonten(keadaan: keadaanContoh(handlerKonten(catat)))),
    );
    await tester.pumpAndSettle();
    for (final label in [
      'Artikel',
      'Kategori',
      'Galeri',
      'Agenda',
      'Pengumuman',
      'Sambutan',
    ]) {
      expect(find.text(label), findsWidgets, reason: 'tab $label');
    }
    expect(find.text('Musyawarah dusun Krajan'), findsOneWidget);
    // Tab lain belum menembak API sebelum dibuka.
    expect(catat.any((r) => r.url.path.endsWith('/konten/galeri')), isFalse);
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(find.text('Musyawarah dusun'), findsOneWidget);
  });

  testWidgets('artikel: badge status, saring draf, detail isi tebal', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabArtikel(keadaan: keadaanContoh(handlerKonten(catat))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Terbit'), findsWidgets);
    expect(find.text('Draf'), findsWidgets);
    expect(find.text('Terjadwal'), findsOneWidget);
    expect(find.text('3 artikel'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Draf'));
    await tester.pumpAndSettle();
    expect(find.text('Draf kegiatan PKK'), findsOneWidget);
    expect(find.text('Musyawarah dusun Krajan'), findsNothing);
    expect(
      catat
          .lastWhere((r) => r.url.path.endsWith('/konten/artikel'))
          .url
          .queryParameters['status'],
      'draf',
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Musyawarah dusun Krajan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disepakati bersama'), findsOneWidget);
    expect(find.textContaining('11 Desember 2026'), findsOneWidget);
    expect(find.byTooltip('Ubah artikel'), findsOneWidget);
    expect(find.byTooltip('Hapus artikel'), findsOneWidget);
  });

  testWidgets('artikel: tambah draf lalu terbit dari formulir', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabArtikel(keadaan: keadaanContoh(handlerKonten(catat))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Judul artikel'),
      'Kerja bakti saluran air',
    );
    await gulirKe(tester, find.widgetWithText(TextField, 'Isi artikel'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Isi artikel'),
      'Warga membersihkan saluran air dusun.',
    );
    await gulirKe(tester, find.text('Simpan draf'));
    await tester.tap(find.text('Simpan draf'));
    await tester.pumpAndSettle();
    var post = catat.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/konten/artikel'),
    );
    expect(post.body, contains('name="status"\r\n\r\ndraf'));
    expect(find.text('Artikel disimpan sebagai draf.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Judul artikel'),
      'Posyandu bulan ini',
    );
    await gulirKe(tester, find.widgetWithText(TextField, 'Isi artikel'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Isi artikel'),
      'Posyandu dibuka pukul sembilan.',
    );
    await gulirKe(tester, find.text('Penerbitan'));
    await tester.tap(find.text('Terbit').last);
    await tester.pumpAndSettle();
    await gulirKe(tester, find.text('Terbitkan artikel'));
    await tester.tap(find.text('Terbitkan artikel'));
    await tester.pumpAndSettle();
    post = catat.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/konten/artikel'),
    );
    expect(post.body, contains('name="status"\r\n\r\nterbit'));
    expect(find.text('Artikel berhasil diterbitkan.'), findsOneWidget);
  });

  testWidgets('operator website tanpa hapus: tombol hapus tidak tampil', (
    tester,
  ) async {
    final catat = <http.Request>[];
    final keadaan = keadaanContoh(
      handlerKonten(catat),
      izin: izinOperatorWebsite,
    );
    await tester.pumpWidget(
      bungkus(Scaffold(body: TabArtikel(keadaan: keadaan))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Musyawarah dusun Krajan'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Ubah artikel'), findsOneWidget);
    expect(find.byTooltip('Hapus artikel'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      bungkus(Scaffold(body: TabKategoriArtikel(keadaan: keadaan))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pembangunan'), findsOneWidget);
    expect(find.byTooltip('Hapus kategori'), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('kategori: tambah dan hapus berkonfirmasi', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabKategoriArtikel(
            keadaan: keadaanContoh(handlerKonten(catat)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('4 artikel'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama kategori'),
      'Pemerintahan',
    );
    await tester.tap(find.text('Simpan kategori'));
    await tester.pumpAndSettle();
    final post = catat.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/konten/kategori'),
    );
    expect(jsonDecode(post.body)['nama'], 'Pemerintahan');
    expect(find.text('Kategori ditambahkan.'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus kategori').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('menjadi tanpa kategori'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(
      catat.any(
        (r) => r.method == 'DELETE' && r.url.path.contains('/konten/kategori/'),
      ),
      isTrue,
    );
  });

  testWidgets('galeri: grid, tambah tanpa foto ditolak, ubah keterangan', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(body: TabGaleri(keadaan: keadaanContoh(handlerKonten(catat)))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Musyawarah dusun'), findsOneWidget);
    expect(find.text('Tanpa keterangan'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan foto'));
    await tester.pumpAndSettle();
    expect(find.text('Foto galeri wajib dipilih.'), findsWidgets);
    expect(
      catat.any((r) => r.method == 'POST' && r.url.path.endsWith('/galeri')),
      isFalse,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Musyawarah dusun'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Keterangan foto'),
      'Musyawarah dusun Krajan',
    );
    await gulirKe(tester, find.text('Simpan foto'));
    await tester.tap(find.text('Simpan foto'));
    await tester.pumpAndSettle();
    final ubah = catat.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/konten/galeri/5'),
    );
    expect(ubah.body, contains('_method'));
    expect(ubah.body, contains('Musyawarah dusun Krajan'));
    expect(find.text('Foto galeri diperbarui.'), findsOneWidget);
  });

  testWidgets('agenda: galat selesai sebelum mulai dari server tampil', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabAgenda(
            keadaan: keadaanContoh(
              handlerKonten(catat, agendaGalatTanggal: true),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Posyandu balita'), findsOneWidget);
    expect(find.text('Mendatang'), findsOneWidget);
    await tester.tap(find.text('Posyandu balita'));
    await tester.pumpAndSettle();
    await gulirKe(tester, find.text('Simpan agenda'));
    await tester.tap(find.text('Simpan agenda'));
    await tester.pumpAndSettle();
    expect(
      find.text('Waktu selesai tidak boleh sebelum waktu mulai.'),
      findsOneWidget,
    );
    // Masih di formulir, tidak ter-pop.
    expect(find.text('Ubah agenda'), findsOneWidget);
  });

  testWidgets('pengumuman: status kedaluwarsa, aktif, belum tampil', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabPengumuman(keadaan: keadaanContoh(handlerKonten(catat))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kedaluwarsa'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('Belum tampil'), findsOneWidget);
    await tester.tap(find.text('Penyaluran bantuan beras').first);
    await tester.pumpAndSettle();
    expect(find.text('Ubah pengumuman'), findsOneWidget);
    await gulirKe(tester, find.text('Simpan pengumuman'));
    await tester.tap(find.text('Simpan pengumuman'));
    await tester.pumpAndSettle();
    expect(
      catat.any(
        (r) => r.method == 'PUT' && r.url.path.contains('/konten/pengumuman/'),
      ),
      isTrue,
    );
    expect(find.text('Pengumuman berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('sambutan: baca, ubah, simpan', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(
        Scaffold(
          body: TabSambutan(keadaan: keadaanContoh(handlerKonten(catat))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Andrew Putra'), findsOneWidget);
    await gulirKe(tester, find.text('Simpan sambutan'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Isi sambutan'),
      'Sambutan baru warga Durian.',
    );
    await tester.tap(find.text('Simpan sambutan'));
    await tester.pumpAndSettle();
    final post = catat.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/konten/sambutan'),
    );
    expect(post.body, contains('Sambutan baru warga Durian.'));
    expect(
      find.text('Sambutan dan foto sampul beranda disimpan.'),
      findsOneWidget,
    );
  });

  testWidgets('perangkat: info saja, masa lewat ditandai, tanpa tombol tulis', (
    tester,
  ) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarPerangkatDesa(keadaan: keadaanContoh(handlerKonten(catat)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Andrew Putra'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Masa jabatan lewat'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
    expect(find.byIcon(Icons.edit_rounded), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sudah lewat'), findsOneWidget);
    expect(find.textContaining('penandatangan surat'), findsOneWidget);
    await gulirKe(tester, find.text('Masih menjabat'));
    expect(find.text('Tidak'), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(
      catat.every((r) => r.method == 'GET'),
      isTrue,
      reason: 'perangkat info saja tidak menembak endpoint tulis',
    );
  });

  testWidgets('statistik: dusun batang cyan, angka dan persen', (tester) async {
    final catat = <http.Request>[];
    await tester.pumpWidget(
      bungkus(LayarStatistik(keadaan: keadaanContoh(handlerKonten(catat)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('29'), findsWidgets);
    expect(find.text('Penduduk per dusun'), findsOneWidget);
    expect(find.text('Krajan'), findsOneWidget);
    expect(find.text('17 · 58,6%'), findsOneWidget);
    final batang = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    expect(batang.first.color, const Color(0xFF00ACC1));
    await gulirKe(tester, find.text('Data belum lengkap'));
    expect(find.text('Nomor telepon kosong'), findsOneWidget);
    expect(find.text('Peristiwa bulan acuan'), findsOneWidget);
  });

  test('api konten: daftar kategori dan statistik terpetakan', () async {
    final k = keadaanContoh(handlerKonten([]));
    final kategori = await k.api.daftarKategoriArtikel();
    expect(kategori.first.nama, 'Pembangunan');
    expect(kategori.first.jumlahArtikel, 4);
    final s = await k.api.statistik();
    expect(s.totalAktif, 29);
    expect(s.kategori('wilayah').first.persenLabel, '58,6%');
  });

  testWidgets('golden tab artikel', (tester) async {
    await tester.pumpWidget(
      bungkus(LayarKonten(keadaan: keadaanContoh(handlerKonten([])))),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarKonten),
      matchesGoldenFile('goldens/konten-artikel.png'),
    );
  });

  testWidgets('golden statistik gelap', (tester) async {
    await tester.pumpWidget(
      bungkus(
        LayarStatistik(keadaan: keadaanContoh(handlerKonten([]))),
        gelap: true,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayarStatistik),
      matchesGoldenFile('goldens/statistik-gelap.png'),
    );
  });
}
