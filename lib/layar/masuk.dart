import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../keadaan.dart';
import '../tema.dart';

/// Layar masuk: identitas desa tampil sebelum kata sandi diminta.
class LayarMasuk extends StatefulWidget {
  const LayarMasuk({super.key, required this.keadaan});

  final KeadaanApp keadaan;

  @override
  State<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends State<LayarMasuk> {
  final _username = TextEditingController();
  final _sandi = TextEditingController();
  bool _memuat = false;
  bool _sandiTerlihat = false;
  String? _galat;

  @override
  void dispose() {
    _username.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_username.text.trim().isEmpty || _sandi.text.isEmpty) {
      setState(() => _galat = 'Nama pengguna dan kata sandi wajib diisi.');
      return;
    }
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      await widget.keadaan.masuk(_username.text.trim(), _sandi.text);
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() => _galat =
            e.galatKolom('username') ?? e.galatKolom('password') ?? e.pesan);
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = widget.keadaan;
    final identitas = keadaan.identitas;
    final tema = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: WarnaDesa.gradasiHeader),
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.paddingOf(context).top + 28, 24, 52),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: identitas?.logoUrl != null
                      ? Image.network(
                          identitas!.logoUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                              Icons.account_balance_rounded,
                              color: WarnaDesa.biru,
                              size: 34),
                        )
                      : const Icon(Icons.account_balance_rounded,
                          color: WarnaDesa.biru, size: 34),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Desa ${identitas?.namaDesa ?? ''}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                      if (identitas != null && identitas.wilayah.isNotEmpty)
                        Text(identitas.wilayah,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85))),
                      Text(keadaan.alamatDesa ?? '',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -24),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Masuk sebagai perangkat desa',
                            style: tema.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          'Gunakan akun panel web desa yang sama.',
                          style: tema.textTheme.bodyMedium?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant),
                        ),
                        if (keadaan.pesanAwal != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tema.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(keadaan.pesanAwal!),
                          ),
                        ],
                        const SizedBox(height: 20),
                        TextField(
                          controller: _username,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nama pengguna',
                            prefixIcon: Icon(Icons.person_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _sandi,
                          obscureText: !_sandiTerlihat,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!_memuat) _masuk();
                          },
                          decoration: InputDecoration(
                            labelText: 'Kata sandi',
                            prefixIcon: const Icon(Icons.lock_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_sandiTerlihat
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded),
                              onPressed: () => setState(
                                  () => _sandiTerlihat = !_sandiTerlihat),
                            ),
                          ),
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
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _memuat ? null : _masuk,
                          child: _memuat
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5, color: Colors.white))
                              : const Text('Masuk'),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed:
                              _memuat ? null : () => keadaan.gantiDesa(),
                          icon: const Icon(Icons.swap_horiz_rounded),
                          label: const Text('Ganti desa'),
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
