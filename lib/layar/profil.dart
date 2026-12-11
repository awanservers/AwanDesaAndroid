import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../keadaan.dart';
import '../model.dart';
import '../tema.dart';

class LayarProfil extends StatelessWidget {
  const LayarProfil({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  Widget build(BuildContext context) {
    final sesi = keadaan.sesi!;
    final identitas = keadaan.identitas;
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: WarnaDesa.biru,
                    child: Text(sesi.profil.inisial,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sesi.profil.nama,
                            style: tema.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text('@${sesi.profil.username}'
                            '${sesi.profil.peranLabel != null ? ' · ${sesi.profil.peranLabel}' : ''}'),
                        if (sesi.profil.email != null)
                          Text(sesi.profil.email!,
                              style: tema.textTheme.bodySmall?.copyWith(
                                  color: tema.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_balance_rounded),
                  title: Text('Desa ${identitas?.namaDesa ?? ''}'),
                  subtitle: Text([
                    if (identitas != null && identitas.wilayah.isNotEmpty)
                      identitas.wilayah,
                    keadaan.alamatDesa ?? '',
                    if (identitas?.versiWebapp != null)
                      'Webapp versi ${identitas!.versiWebapp}',
                  ].join('\n')),
                  isThreeLine: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(keadaan.gelap
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded),
                  title: const Text('Tema gelap'),
                  subtitle: const Text('Sama dengan tema panel web Anda.'),
                  value: keadaan.gelap,
                  onChanged: (v) => keadaan.aturTema(v ? 'dark' : 'light'),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.lock_rounded),
                  title: const Text('Ganti kata sandi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => LayarGantiSandi(keadaan: keadaan)),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.phone_android_rounded),
                  title: const Text('Perangkat terhubung'),
                  subtitle: const Text('HP yang masuk dengan akun Anda.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => LayarPerangkat(keadaan: keadaan)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Ganti desa'),
                  subtitle: const Text(
                      'Putus dari desa ini dan hubungkan ke desa lain.'),
                  onTap: () => _konfirmasi(
                    context,
                    judul: 'Ganti desa?',
                    isi: 'Anda akan keluar dari Desa '
                        '${identitas?.namaDesa ?? ''} dan diminta '
                        'menghubungkan desa lain.',
                    labelYa: 'Ganti desa',
                    aksi: keadaan.gantiDesa,
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(Icons.logout_rounded,
                      color: tema.colorScheme.error),
                  title: Text('Keluar',
                      style: TextStyle(color: tema.colorScheme.error)),
                  subtitle:
                      const Text('Token HP ini dicabut dari server desa.'),
                  onTap: () => _konfirmasi(
                    context,
                    judul: 'Keluar dari aplikasi?',
                    isi: 'Anda harus masuk lagi dengan nama pengguna dan '
                        'kata sandi panel.',
                    labelYa: 'Keluar',
                    aksi: keadaan.keluar,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('AwanDesa versi 0.1.0',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodySmall
                  ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  Future<void> _konfirmasi(
    BuildContext context, {
    required String judul,
    required String isi,
    required String labelYa,
    required Future<void> Function() aksi,
  }) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(labelYa)),
        ],
      ),
    );
    if (ya == true) await aksi();
  }
}

class LayarGantiSandi extends StatefulWidget {
  const LayarGantiSandi({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarGantiSandi> createState() => _LayarGantiSandiState();
}

class _LayarGantiSandiState extends State<LayarGantiSandi> {
  final _saatIni = TextEditingController();
  final _baru = TextEditingController();
  final _ulangi = TextEditingController();
  bool _memuat = false;
  String? _galat;

  @override
  void dispose() {
    _saatIni.dispose();
    _baru.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_baru.text.length < 10) {
      setState(() => _galat = 'Kata sandi baru minimal 10 karakter.');
      return;
    }
    if (_baru.text != _ulangi.text) {
      setState(() => _galat = 'Konfirmasi kata sandi baru tidak sama.');
      return;
    }
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      await widget.keadaan.api
          .gantiSandi(saatIni: _saatIni.text, baru: _baru.text);
      // Semua token dicabut server: kembali ke layar masuk.
      if (mounted) Navigator.of(context).pop();
      widget.keadaan.pesanAwal =
          'Kata sandi berhasil diganti. Silakan masuk lagi.';
      await widget.keadaan.sesiBerakhir();
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() => _galat =
            e.galatKolom('password_saat_ini') ??
                e.galatKolom('password_baru') ??
                e.pesan);
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti kata sandi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _saatIni,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata sandi saat ini',
                      prefixIcon: Icon(Icons.lock_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _baru,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata sandi baru (minimal 10 karakter)',
                      prefixIcon: Icon(Icons.lock_reset_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _ulangi,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Ulangi kata sandi baru',
                      prefixIcon: Icon(Icons.lock_reset_rounded),
                    ),
                  ),
                  if (_galat != null) ...[
                    const SizedBox(height: 12),
                    Text(_galat!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _memuat ? null : _simpan,
                    child: _memuat
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : const Text('Simpan kata sandi baru'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sesudah diganti, semua HP dan sesi panel web akun Anda '
                    'keluar dan harus masuk lagi.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LayarPerangkat extends StatefulWidget {
  const LayarPerangkat({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarPerangkat> createState() => _LayarPerangkatState();
}

class _LayarPerangkatState extends State<LayarPerangkat> {
  List<TokenPerangkat>? _daftar;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final hasil = await widget.keadaan.api.daftarToken();
      if (mounted) setState(() => _daftar = hasil);
    } on GalatApi catch (e) {
      if (e.tokenTidakBerlaku) {
        await widget.keadaan.sesiBerakhir();
        return;
      }
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  String _tanggal(String? iso) {
    if (iso == null) return 'belum pernah dipakai';
    final t = DateTime.tryParse(iso);
    if (t == null) return iso;
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${t.day} ${bulan[t.month - 1]} ${t.year}';
  }

  Future<void> _putus(TokenPerangkat token) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Putus perangkat ini?'),
        content: Text(token.perangkatIni
            ? 'Ini HP yang sedang Anda pakai. Anda akan keluar dari aplikasi.'
            : '${token.namaPerangkat} akan keluar dan harus masuk lagi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Putus')),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await widget.keadaan.api.cabutToken(token.id);
      if (token.perangkatIni) {
        await widget.keadaan.sesiBerakhir();
      } else {
        await _muat();
      }
    } on GalatApi catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.pesan)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat terhubung')),
      body: _galat != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_galat!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _muat,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _daftar == null
              ? const Center(child: CircularProgressIndicator())
              : _daftar!.isEmpty
                  ? const Center(child: Text('Belum ada perangkat terhubung.'))
                  : RefreshIndicator(
                      onRefresh: _muat,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: _daftar!.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final token = _daftar![i];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: const Icon(Icons.phone_android_rounded),
                              title: Text(token.namaPerangkat,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                '${token.perangkatIni ? 'Perangkat ini · ' : ''}'
                                'Terakhir dipakai ${_tanggal(token.terakhirDipakaiPada)}',
                              ),
                              trailing: TextButton(
                                onPressed: () => _putus(token),
                                child: const Text('Putus'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
