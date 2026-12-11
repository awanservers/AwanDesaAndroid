# AwanDesa Android

Aplikasi Flutter untuk perangkat desa, terhubung ke webapp AwanDesa
desa masing-masing lewat API `/api/v1`. Satu aplikasi untuk semua
desa yang memasang AwanDesa; tidak ada server pusat.

- Package: `id.biz.awandesa.app` (tetap selamanya)
- Minimum Android 10 (API 29), APK arm64
- Syarat desa: webapp AwanDesa **v0.9.0 atau lebih baru** dan alamat
  desa memakai **HTTPS**
- Menu mengikuti izin akun: Penduduk, Keluarga, Layanan Surat,
  Konten, Pengaduan, Inventaris (kelola), Beranda, Perangkat Desa,
  Statistik (info), Profil. Backup, log aktivitas, update, akun
  pengguna, dan kategori master tetap di panel web.

## Pasang (sideload)

1. Unduh `AwanDesaAndroid-vX.Y.Z.apk` dari halaman Releases repo ini.
2. Buka berkasnya di HP, izinkan "pasang aplikasi tidak dikenal"
   untuk aplikasi yang membuka berkas (mis. Files/Chrome) bila diminta.
3. Pasang. Update berikutnya cukup pasang APK baru menimpa yang lama,
   tidak perlu uninstall.

Distribusi Play Store menyusul; APK ditandatangani kunci rilis resmi
yang sama sejak v1, jadi jalur update tidak terputus.

## Hubungkan ke desa

1. Di panel web desa, admin membuka **Akun Pengguna → Aplikasi HP**.
2. Di app, pindai QR "Hubungkan Aplikasi HP" (isinya hanya alamat
   desa, bukan kata sandi), atau ketik alamat desa sebagai cadangan.
3. Nama dan logo desa tampil untuk dicek, lalu masuk memakai akun
   panel yang sama. Izin menu mengikuti role akun.
4. HP hilang? Admin memutus perangkat itu dari tab Aplikasi HP di
   panel; token HP tersebut langsung tidak berlaku.

## Rilis (pengembang)

Push ke `main` hanya menjalankan analyze + test. Rilis dibuat dengan
tag `vX.Y.Z`: workflow membangun APK release arm64 bertanda tangan
kunci resmi dari GitHub Secrets (`AWANDESA_KEYSTORE_BASE64`,
`AWANDESA_KEYSTORE_PASSWORD`, `AWANDESA_KEY_ALIAS`,
`AWANDESA_KEY_PASSWORD`) lalu menerbitkan GitHub Release berisi
`AwanDesaAndroid-vX.Y.Z.apk` + `.sha256`. Build release tanpa
`android/key.properties` sengaja gagal — tidak ada APK debug yang
terbit diam-diam.
