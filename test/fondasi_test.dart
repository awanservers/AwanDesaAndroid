import 'dart:convert';

import 'package:awandesa_android/alamat.dart';
import 'package:awandesa_android/api.dart';
import 'package:awandesa_android/menu.dart';
import 'package:awandesa_android/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('alamat desa', () {
    test('QR URL dasar diterima apa adanya', () {
      final hasil = normalisasiAlamatDesa('https://awandesa.biz.id');
      expect(hasil.berhasil, isTrue);
      expect(hasil.alamat, 'https://awandesa.biz.id');
    });

    test('ketikan tanpa skema dan dengan path dinormalkan', () {
      expect(normalisasiAlamatDesa('awandesa.biz.id/').alamat,
          'https://awandesa.biz.id');
      expect(normalisasiAlamatDesa('https://desa.id/admin?x=1').alamat,
          'https://desa.id');
    });

    test('HTTP murni ditolak pesan jelas', () {
      final hasil = normalisasiAlamatDesa('http://awandesa.biz.id');
      expect(hasil.berhasil, isFalse);
      expect(hasil.pesanGalat, contains('HTTPS'));
    });

    test('kosong dan ngawur ditolak', () {
      expect(normalisasiAlamatDesa('  ').berhasil, isFalse);
      expect(normalisasiAlamatDesa('bukan alamat').berhasil, isFalse);
    });
  });

  group('model', () {
    test('identitas terparse termasuk wilayah', () {
      final id = IdentitasDesa.dariJson({
        'nama_desa': 'Durian',
        'kecamatan': 'Prambanan',
        'kabupaten': 'Klaten',
        'provinsi': 'Jawa Tengah',
        'logo_url': null,
        'versi_webapp': '0.9.0',
        'versi_api': 'v1',
        'versi_app_minimum': '0.1.0',
      });
      expect(id.namaDesa, 'Durian');
      expect(id.wilayah, 'Kec. Prambanan, Kab. Klaten, Jawa Tengah');
      expect(id.versiWebapp, '0.9.0');
    });

    test('sesi login terparse dengan izin', () {
      final sesi = SesiAkun.dariJson({
        'token': 'abc',
        'profil': {
          'id': 1,
          'name': 'Andrew Putra',
          'username': 'andrew',
          'peran_label': 'Admin',
          'tema': 'dark',
        },
        'izin': ['penduduk.lihat', 'surat.lihat'],
        'identitas': {'nama_desa': 'Durian'},
      });
      expect(sesi.token, 'abc');
      expect(sesi.profil.inisial, 'AP');
      expect(sesi.punyaIzin('penduduk.lihat'), isTrue);
      expect(sesi.punyaIzin('inventaris.lihat'), isFalse);
    });
  });

  group('menu sesuai izin', () {
    test('tanpa izin hanya Profil', () {
      final modul = modulUntukIzin(const []);
      expect(modul.map((m) => m.kunci), ['profil']);
    });

    test('izin sebagian hanya modul itu + Profil', () {
      final modul =
          modulUntukIzin(const ['penduduk.lihat', 'pengaduan.lihat']);
      expect(modul.map((m) => m.kunci),
          ['penduduk', 'pengaduan', 'profil']);
    });

    test('semua izin menampilkan 9 modul scope', () {
      final modul = modulUntukIzin(const [
        'penduduk.lihat', 'keluarga.lihat', 'surat.lihat', 'konten.lihat',
        'pengaduan.lihat', 'inventaris.lihat', 'perangkat.lihat',
        'statistik.lihat',
      ]);
      expect(modul.length, 9);
    });
  });

  group('klien API', () {
    test('identitas publik terparse dari amplop data', () async {
      final klien = KlienApi(
        alamatDasar: 'https://awandesa.biz.id',
        klien: MockClient((req) async {
          expect(req.url.path, '/api/v1/identitas');
          expect(req.headers['X-AwanDesa-App'], isNotNull);
          return http.Response(
            jsonEncode({
              'data': {'nama_desa': 'Durian', 'versi_webapp': '0.9.0'}
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final id = await klien.identitas();
      expect(id.namaDesa, 'Durian');
    });

    test('login salah: pesan server + galat kolom tampil', () async {
      final klien = KlienApi(
        alamatDasar: 'https://awandesa.biz.id',
        klien: MockClient((req) async => http.Response(
              jsonEncode({
                'pesan': 'Nama pengguna atau kata sandi salah.',
                'kode': 'kredensial_salah',
                'errors': {
                  'username': ['Nama pengguna atau kata sandi salah.']
                },
              }),
              422,
            )),
      );
      await expectLater(
        klien.login(username: 'x', password: 'y', namaPerangkat: 'HP'),
        throwsA(isA<GalatApi>()
            .having((e) => e.pesan, 'pesan', contains('salah'))
            .having((e) => e.galatKolom('username'), 'kolom',
                contains('salah'))),
      );
    });

    test('401 ditandai token tidak berlaku', () async {
      final klien = KlienApi(
        alamatDasar: 'https://awandesa.biz.id',
        token: 'usang',
        klien: MockClient((req) async {
          expect(req.headers['Authorization'], 'Bearer usang');
          return http.Response(
              jsonEncode({'pesan': 'Token tidak berlaku.', 'kode': 'token_tidak_berlaku'}),
              401);
        }),
      );
      await expectLater(
        klien.saya(),
        throwsA(isA<GalatApi>().having((e) => e.tokenTidakBerlaku, '401', isTrue)),
      );
    });

    test('alamat bukan AwanDesa (404 HTML) pesan jelas', () async {
      final klien = KlienApi(
        alamatDasar: 'https://contoh.id',
        klien: MockClient(
            (req) async => http.Response('<html>404</html>', 404)),
      );
      await expectLater(
        klien.identitas(),
        throwsA(isA<GalatApi>()
            .having((e) => e.pesan, 'pesan', contains('API AwanDesa'))),
      );
    });
  });
}
