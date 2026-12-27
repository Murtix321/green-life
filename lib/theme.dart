import 'package:flutter/material.dart';

/// "Bitki defteri" renkleri ve tipografisi: kraft kapak, kâğıt sayfa, mürekkep, orman yeşili.
class GL {
  static const kraft = Color(0xFFC9AD83); // defter kapağı (zemin)
  static const paper = Color(0xFFFBF6EA); // sayfa
  static const paperDeep = Color(0xFFF2EAD6); // sayfa içindeki koyu alan
  static const line = Color(0xFFD8CBB0); // cetvel çizgisi / kenarlık
  static const tape = Color(0xFFE9D9A8); // kâğıt bant

  static const ink = Color(0xFF2B241A); // ana yazı
  static const muted = Color(0xFF574B33); // ikincil yazı (kâğıt üstünde)
  static const green = Color(0xFF2F4A33); // ana düğme (orman)
  static const greenDark = Color(0xFF4D5D2B); // vurgu yazı (yosun)
  static const brick = Color(0xFFA8442A); // damga, uyarı
  static const goldLight = Color(0xFFF3D27A);
  static const gold = Color(0xFFE3B62F);
  static const warn = Color(0xFF9B3B22);
  static const warnDot = brick;
  static const danger = Color(0xFF9B2C1A);
  static const water = Color(0xFF3F7C9B);

  static const font = 'NunitoSans';
  static const serif = 'Fraunces';
  static const hand = 'Caveat';

  /// Sayfa başlığı.
  static const title = TextStyle(fontFamily: serif, fontWeight: FontWeight.w700, fontSize: 29, height: 1.15, color: ink);

  /// Bölüm / kart başlığı.
  static const heading = TextStyle(fontFamily: serif, fontWeight: FontWeight.w700, fontSize: 20, height: 1.2, color: ink);

  /// El yazısı not.
  static const note = TextStyle(fontFamily: hand, fontWeight: FontWeight.w600, fontSize: 21, height: 1.15, color: ink);

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: font,
      colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, surface: paper),
      scaffoldBackgroundColor: kraft,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink, fontFamily: font),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: ink),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(paper),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? green : const Color(0xFFB9A57E)),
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
