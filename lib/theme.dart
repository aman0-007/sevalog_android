import 'package:material_ui/material_ui.dart';

/// The colours of the website. Use them for pictures, badges and one accent per screen.
abstract final class Brand {
  static const ink = Color(0xFF101010);
  static const red = Color(0xFFFF4B3E);
  static const green = Color(0xFF00A86B);
  static const blue = Color(0xFF3A5BFF);
  static const yellow = Color(0xFFFFC400);
  static const pink = Color(0xFFFFB3D1);
  static const mint = Color(0xFFB9F0D6);
  static const sky = Color(0xFFC3CEFF);
  static const peach = Color(0xFFFFD0CB);
  static const sand = Color(0xFFFFE79A);
  static const orange = Color(0xFFFF8A1F);
  static const soil = Color(0xFF9A6A45);
}

/// The calm colours that most of a screen is made of.
@immutable
class Tone extends ThemeExtension<Tone> {
  const Tone({
    required this.page,
    required this.card,
    required this.line,
    required this.text,
    required this.soft,
    required this.button,
    required this.onButton,
    required this.error,
    required this.hero,
  });

  final Color page, card, line, text, soft, button, onButton, error;

  /// The one coloured surface of a screen.
  final Color hero;

  static const light = Tone(
    page: Colors.white,
    card: Color(0xFFF4F5F1),
    line: Color(0xFFDADCD5),
    text: Brand.ink,
    soft: Color(0xFF5C5F59),
    button: Brand.ink,
    onButton: Colors.white,
    error: Color(0xFFC4251A),
    hero: Brand.sky,
  );

  static const dark = Tone(
    page: Color(0xFF131313),
    card: Color(0xFF1F1F1F),
    line: Color(0xFF3A3A3A),
    text: Color(0xFFF5F5F1),
    soft: Color(0xFFB2B3AD),
    button: Color(0xFFF5F5F1),
    onButton: Brand.ink,
    error: Color(0xFFFF8A80),
    hero: Color(0xFF262C4A),
  );

  @override
  Tone copyWith() => this;

  @override
  Tone lerp(Tone? other, double t) => other == null || t < .5 ? this : other;
}

extension ToneOf on BuildContext {
  Tone get tone => Theme.of(this).extension<Tone>()!;
}

/// True when the phone asks for less movement.
bool isCalm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

ThemeData appTheme(Brightness brightness) {
  final tone = brightness == Brightness.light ? Tone.light : Tone.dark;
  TextStyle style(double size, FontWeight weight, double height, [double spacing = 0, Color? color]) =>
      TextStyle(fontSize: size, fontWeight: weight, height: height, letterSpacing: spacing, color: color ?? tone.text);
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Familjen Grotesk',
    scaffoldBackgroundColor: tone.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Brand.blue,
      brightness: brightness,
      primary: tone.text,
      onPrimary: tone.page,
      surface: tone.page,
      onSurface: tone.text,
      error: tone.error,
    ),
    extensions: [tone],
    textTheme: TextTheme(
      displaySmall: style(38, FontWeight.w700, 1.08, -1),
      headlineMedium: style(30, FontWeight.w700, 1.12, -.7),
      titleLarge: style(21, FontWeight.w700, 1.2, -.3),
      titleMedium: style(17, FontWeight.w600, 1.3),
      bodyLarge: style(17, FontWeight.w400, 1.45),
      bodyMedium: style(16, FontWeight.w400, 1.45),
      bodySmall: style(14, FontWeight.w400, 1.4, 0, tone.soft),
      labelLarge: style(17, FontWeight.w600, 1.2),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: tone.text,
      selectionHandleColor: Brand.blue,
      selectionColor: Brand.blue.withValues(alpha: .25),
    ),
  );
}
