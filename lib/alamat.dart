/// Normalisasi alamat desa dari QR / ketikan manual (kontrak §2.1).
/// Hanya HTTPS yang diterima; HTTP murni ditolak dengan pesan jelas.
class HasilAlamat {
  const HasilAlamat.berhasil(this.alamat) : pesanGalat = null;
  const HasilAlamat.gagal(this.pesanGalat) : alamat = null;

  /// URL dasar ternormalisasi, mis. https://awandesa.biz.id
  final String? alamat;
  final String? pesanGalat;

  bool get berhasil => alamat != null;
}

HasilAlamat normalisasiAlamatDesa(String masukan) {
  var teks = masukan.trim();
  if (teks.isEmpty) {
    return const HasilAlamat.gagal('Alamat desa wajib diisi.');
  }
  // QR berisi URL dasar; ketikan boleh tanpa skema.
  if (!teks.contains('://')) teks = 'https://$teks';
  final uri = Uri.tryParse(teks);
  if (uri == null ||
      uri.host.isEmpty ||
      (!uri.host.contains('.') && uri.host != 'localhost')) {
    return const HasilAlamat.gagal(
        'Alamat desa tidak terbaca. Periksa lagi, contoh: awandesa.biz.id');
  }
  if (uri.scheme == 'http') {
    return const HasilAlamat.gagal(
        'Alamat desa masih HTTP. Aplikasi hanya menerima HTTPS demi '
        'keamanan kata sandi. Minta admin desa mengaktifkan sertifikat '
        'HTTPS di hosting, lalu coba lagi.');
  }
  if (uri.scheme != 'https') {
    return const HasilAlamat.gagal(
        'Alamat desa harus memakai HTTPS, contoh: https://awandesa.biz.id');
  }
  // Buang path/query/fragment: yang dipakai hanya asal (scheme+host+port).
  final dasar = Uri(
    scheme: 'https',
    host: uri.host.toLowerCase(),
    port: uri.hasPort && uri.port != 443 ? uri.port : null,
  );
  return HasilAlamat.berhasil(dasar.toString().replaceAll(RegExp(r'/$'), ''));
}
