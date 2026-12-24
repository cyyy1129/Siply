import 'package:flutter/material.dart';

/// A single accent system: violet for actions, blue for water, mint for success.
class SiplyColors {
  static const lavender = Color(0xFFCFC5F1);
  static const lavenderLight = Color(0xFFF0ECFC);
  static const primary = Color(0xFF7560B5);
  static const primaryDark = Color(0xFF59448D);
  static const blue = Color(0xFFA8D8EA);
  static const blueLight = Color(0xFFEAF7FC);
  static const mint = Color(0xFFC6E7DB);
  static const mintLight = Color(0xFFE9F7F1);
  static const mintInk = Color(0xFF2E715D);
  static const bg = Color(0xFFF8F7FC);
  static const ink = Color(0xFF29263D);
  static const muted = Color(0xFF6E6982);
  static const border = Color(0xFFDAD7EA);
  static const glass = Color(0xE6FFFFFF);
  static const glassEdge = Color(0xEFFFFFFF);
  static const rose = Color(0xFFF5C8D9);
  static const shadow = Color(0x1458497C);
}

ThemeData siplyTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: SiplyColors.primary).copyWith(
    primary: SiplyColors.primaryDark,
    onPrimary: Colors.white,
    secondary: SiplyColors.primary,
    onSecondary: Colors.white,
    secondaryContainer: SiplyColors.lavenderLight,
    onSecondaryContainer: SiplyColors.primaryDark,
    surface: Colors.white,
    onSurface: SiplyColors.ink,
    outline: SiplyColors.border,
    error: const Color(0xFFB23D58),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1.8, height: 1.08, color: SiplyColors.ink),
      headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.1, height: 1.15, color: SiplyColors.ink),
      headlineSmall: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -.6, height: 1.2, color: SiplyColors.ink),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3, color: SiplyColors.ink),
      titleMedium: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -.15, color: SiplyColors.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: SiplyColors.ink),
      bodySmall: TextStyle(fontSize: 12, height: 1.45, color: SiplyColors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: SiplyColors.primaryDark,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 54),
      elevation: 2,
      shadowColor: SiplyColors.primary.withOpacity(.32),
      shape: shape,
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: .05),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: SiplyColors.primaryDark,
      minimumSize: const Size(0, 52),
      shape: shape,
      side: const BorderSide(color: SiplyColors.border),
      backgroundColor: const Color(0xBFFFFFFF),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    )),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xC8FFFFFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
      prefixIconColor: SiplyColors.primary,
      suffixIconColor: SiplyColors.muted,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: const BorderSide(color: SiplyColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: const BorderSide(color: SiplyColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: const BorderSide(color: SiplyColors.primary, width: 1.7)),
      labelStyle: const TextStyle(color: SiplyColors.muted),
      floatingLabelStyle: const TextStyle(color: SiplyColors.primaryDark, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: SiplyColors.lavender,
      disabledColor: SiplyColors.lavenderLight,
      side: const BorderSide(color: SiplyColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      labelStyle: const TextStyle(color: SiplyColors.ink, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: SiplyColors.lavenderLight,
      elevation: 0,
      height: 70,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: SiplyColors.ink,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SiplyColors.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    ),
  );
}

/// App-wide backdrop; all foreground controls are still normal Flutter widgets.
class SiplyBackdrop extends StatelessWidget {
  final Widget child;
  const SiplyBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFECE7F9), Color(0xFFEFF2FA), Color(0xFFE7F4F5), Color(0xFFE6F3EF)],
        stops: [0, .37, .69, 1],
      ),
    ),
    child: Stack(fit: StackFit.expand, children: [
      const IgnorePointer(child: CustomPaint(painter: _BackdropPainter())),
      child,
    ]),
  );
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void glow(Offset center, double radius, Color color) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(center, radius, Paint()..shader = RadialGradient(
        colors: [color.withOpacity(.26), color.withOpacity(0)],
      ).createShader(rect));
    }
    final span = size.longestSide;
    glow(Offset(w * .10, h * .12), span * .57, SiplyColors.lavender);
    glow(Offset(w * .95, h * .35), span * .62, SiplyColors.blue);
    glow(Offset(w * .93, h * .98), span * .55, SiplyColors.mint);
    final wave = Path()..moveTo(w * .58, 0)
      ..cubicTo(w * .63, h * .13, w * .83, h * .03, w, h * .17);
    canvas.drawPath(wave, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white.withOpacity(.55));
    canvas.drawPath(wave.shift(const Offset(0, 12)), Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Colors.white.withOpacity(.26));
  }
  @override bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}
