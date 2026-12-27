import 'package:flutter/material.dart';

/// Adaçayı yeşili, krem başlık, beyaz panel, turuncu vurgu.
class GL {
  static const sage = Color(0xFF55795D); // yeşil zemin ve kartlar
  static const cream = Color(0xFFF4E9AA); // yeşil üstünde başlık
  static const orange = Color(0xFFF0A058); // asıl eylem
  static const kraft = sage;
  static const paper = Color(0xFFFFFFFF); // kart
  static const paperDeep = Color(0xFFF5F6F3); // panel zemini
  static const line = Color(0xFFE2E6DF);
  static const tape = cream;

  static const ink = Color(0xFF16211A);
  static const muted = Color(0xFF5A645D);
  static const green = Color(0xFF3A5A44); // koyu yeşil (düğme, seçili)
  static const greenDark = Color(0xFF3A5A44);
  static const brick = Color(0xFFA85A1C); // turuncunun yazıda okunan koyusu
  static const goldLight = cream;
  static const gold = Color(0xFFE3B62F);
  static const warn = Color(0xFF9B3B22);
  static const warnDot = brick;
  static const danger = Color(0xFF9B2C1A);
  static const water = Color(0xFF3F7C9B);

  static const font = 'Urbanist';
  static const serif = 'Urbanist';
  static const hand = 'Urbanist';

  /// Sayfa başlığı.
  static const title = TextStyle(fontFamily: font, fontWeight: FontWeight.w800, fontSize: 32, height: 1.1, letterSpacing: -.5, color: ink);

  /// Bölüm / kart başlığı.
  static const heading = TextStyle(fontFamily: font, fontWeight: FontWeight.w800, fontSize: 20, height: 1.2, color: ink);

  /// Alt başlık.
  static const note = TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 16, height: 1.3, color: ink);

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: font,
      colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, surface: paper),
      scaffoldBackgroundColor: paperDeep,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink, fontFamily: font),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: ink),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(paper),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? green : const Color(0xFFB7C0B8)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.transparent),
      dialogTheme: const DialogTheme(backgroundColor: paper),
    );
  }
}

/// Ekranlar arası geçiş: defter sayfası gibi yandan hafifçe kayarak açılır.
Route<T> glRoute<T>(Widget page, {bool fullscreen = false}) {
  return PageRouteBuilder<T>(
    fullscreenDialog: fullscreen,
    transitionDuration: const Duration(milliseconds: 480),
    reverseTransitionDuration: const Duration(milliseconds: 360),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: fullscreen ? const Offset(0, 0.06) : const Offset(0.08, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}
