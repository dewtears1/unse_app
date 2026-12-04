import 'package:flutter/material.dart';

/// 한국 전통 색 (오방색 + 한지)
class Hanok {
  Hanok._();
  static const hanji = Color(0xFFF5EEDF); // 한지 바탕
  static const hanjiDeep = Color(0xFFEDE2CB);
  static const paper = Color(0xFFFFFBF3); // 카드
  static const meok = Color(0xFF2D2A26); // 먹
  static const yeonji = Color(0xFFB0413E); // 연지(단청 주홍)
  static const jjok = Color(0xFF2E4A7D); // 쪽빛
  static const cheongrok = Color(0xFF2F7F73); // 청록
  static const geum = Color(0xFFC9A042); // 금
  static const hwang = Color(0xFFE8B84A); // 황
  static const muted = Color(0xFF8A7F6E); // 흐린 먹

  static const serif = 'GowunBatang';
  /// 한자 등 고운 글꼴에 없는 글자는 기기 글꼴로 (미리보기 테스트에선 Noto CJK)
  static const fallback = ['NotoSerifCJK'];
  static const sans = 'GowunDodum';
}

ThemeData buildHanokTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Hanok.yeonji,
    primary: Hanok.yeonji,
    secondary: Hanok.jjok,
    tertiary: Hanok.cheongrok,
    surface: Hanok.paper,
    onSurface: Hanok.meok,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: Hanok.sans, useMaterial3: true);
  final text = base.textTheme.apply(bodyColor: Hanok.meok, displayColor: Hanok.meok, fontFamilyFallback: Hanok.fallback);
  TextStyle? serif(TextStyle? s) => s?.copyWith(fontFamily: Hanok.serif, fontWeight: FontWeight.w700);

  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: text.copyWith(
      headlineSmall: serif(text.headlineSmall),
      titleLarge: serif(text.titleLarge),
      titleMedium: serif(text.titleMedium),
      titleSmall: serif(text.titleSmall),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Hanok.meok,
      centerTitle: true,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: TextStyle(
          fontFamily: Hanok.serif, fontFamilyFallback: Hanok.fallback, fontSize: 21, fontWeight: FontWeight.w700, color: Hanok.meok),
    ),
    cardTheme: CardThemeData(
      color: Hanok.paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: Hanok.geum.withValues(alpha: 0.45)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Hanok.yeonji,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6), side: BorderSide(color: Hanok.geum.withValues(alpha: 0.5))),
      backgroundColor: Hanok.paper,
      selectedColor: Hanok.yeonji.withValues(alpha: 0.15),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Hanok.paper,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Hanok.geum.withValues(alpha: 0.45)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Hanok.geum.withValues(alpha: 0.45)),
      ),
    ),
    dividerColor: Hanok.geum.withValues(alpha: 0.35),
    snackBarTheme: const SnackBarThemeData(backgroundColor: Hanok.meok, behavior: SnackBarBehavior.floating),
  );
}
