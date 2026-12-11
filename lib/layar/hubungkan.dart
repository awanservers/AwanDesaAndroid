import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../keadaan.dart';
import '../tema.dart';

/// Layar pertama: hubungkan ke desa lewat QR panel atau ketik alamat.
class LayarHubungkan extends StatefulWidget {
  const LayarHubungkan({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarHubungkan> createState() => _LayarHubungkanState();
}

class _LayarHubungkanState extends State<LayarHubungkan> {
  final _alamat = TextEditingController();
  bool _memuat = false;
  String? _galat;

  @override
  void dispose() {
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _hubungkan(String masukan) async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      await widget.keadaan.hubungkan(masukan);
    } on GalatApi catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _pindai() async {
    final hasil = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const LayarPindaiQr()),
    );
    if (hasil != null && hasil.isNotEmpty) {
      _alamat.text = hasil;
      await _hubungkan(hasil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: WarnaDesa.gradasiHeader),
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.paddingOf(context).top + 36, 24, 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.account_balance_rounded,
                      color: Colors.white, size: 32),
                ),
                const SizedBox(height: 16),
                const Text('AwanDesa',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Aplikasi perangkat desa',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 15)),
              ],
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -28),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Hubungkan ke desa Anda',
                            style: tema.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(
                          'Pindai QR "Hubungkan Aplikasi HP" di panel web '
                          '(menu Akun Pengguna), atau ketik alamat website desa.',
                          style: tema.textTheme.bodyMedium?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _memuat ? null : _pindai,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: const Text('Pindai QR dari panel'),
                        ),
                        const SizedBox(height: 16),
                        Row(children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('atau ketik alamat',
                                style: tema.textTheme.bodySmall),
                          ),
                          const Expanded(child: Divider()),
                        ]),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _alamat,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Alamat website desa',
                            hintText: 'awandesa.biz.id',
                            prefixIcon: Icon(Icons.language_rounded),
                          ),
                          onSubmitted: (v) {
                            if (!_memuat) _hubungkan(v);
                          },
                        ),
                        if (_galat != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tema.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.error_outline_rounded,
                                    color: tema.colorScheme.onErrorContainer,
                                    size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_galat!,
                                      style: TextStyle(
                                          color:
                                              tema.colorScheme.onErrorContainer)),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed:
                              _memuat ? null : () => _hubungkan(_alamat.text),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: _memuat
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2.5))
                              : const Text('Hubungkan'),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Satu aplikasi untuk semua desa yang memasang AwanDesa. '
                          'Alamat harus HTTPS.',
                          textAlign: TextAlign.center,
                          style: tema.textTheme.bodySmall?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LayarPindaiQr extends StatefulWidget {
  const LayarPindaiQr({super.key});

  @override
  State<LayarPindaiQr> createState() => _LayarPindaiQrState();
}

class _LayarPindaiQrState extends State<LayarPindaiQr> {
  bool _sudah = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai QR desa')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (tangkapan) {
              if (_sudah) return;
              final nilai = tangkapan.barcodes.firstOrNull?.rawValue;
              if (nilai != null && nilai.isNotEmpty) {
                _sudah = true;
                Navigator.of(context).pop(nilai);
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Arahkan kamera ke QR "Hubungkan Aplikasi HP" di panel web desa.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
