import 'package:material_ui/material_ui.dart';

/// Identitas visual AwanDesa: biru desa panel + aksen teal.
/// Bukan palet SATSET (itu aplikasi musik user).
abstract final class WarnaDesa {
  static const biruTua = Color(0xFF083B6E);
  static const biru = Color(0xFF0A5CAB);
  static const biruMuda = Color(0xFF0E7CC4);
  static const teal = Color(0xFF0E9F8A);
  static const latarTerang = Color(0xFFF2F6FA);
  static const latarGelap = Color(0xFF0C1622);
  static const permukaanGelap = Color(0xFF142435);

  static const gradasiHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [biruTua, biru, biruMuda],
  );
}

ThemeData temaAwanDesa(Brightness kecerahan) {
  final gelap = kecerahan == Brightness.dark;
  final skema = ColorScheme.fromSeed(
    seedColor: WarnaDesa.biru,
    brightness: kecerahan,
    primary: gelap ? const Color(0xFF5FB2E8) : WarnaDesa.biru,
    secondary: WarnaDesa.teal,
    surface: gelap ? WarnaDesa.permukaanGelap : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: skema,
    scaffoldBackgroundColor:
        gelap ? WarnaDesa.latarGelap : WarnaDesa.latarTerang,
    cardTheme: CardThemeData(
      elevation: 0,
      color: skema.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: gelap
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE1EAF2),
        ),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: gelap
          ? Colors.white.withValues(alpha: 0.05)
          : const Color(0xFFF7FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
            color: gelap
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFD5E2EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
            color: gelap
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFD5E2EE)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: skema.surface,
      indicatorColor: WarnaDesa.biru.withValues(alpha: gelap ? 0.35 : 0.12),
      labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
  );
}
