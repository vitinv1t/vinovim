import 'package:material_ui/material_ui.dart';

/// VINOVIM colour tokens.
///
/// Dark, near-black canvases let the iridescent brand material (pink →
/// magenta → violet → blue) carry the identity. Colour is used sparingly:
/// primary actions, focus, progress and the brand marks.
abstract final class VvColors {
  // Canvas
  static const Color void_ = Color(0xFF050409);
  static const Color canvas = Color(0xFF0A0810);
  static const Color surface = Color(0xFF110E19);
  static const Color surfaceHigh = Color(0xFF181423);
  static const Color surfaceHigher = Color(0xFF221C31);
  static const Color stroke = Color(0x14FFFFFF);
  static const Color strokeStrong = Color(0x29FFFFFF);
  static const Color scrim = Color(0xB3050409);

  // Text
  static const Color text = Color(0xFFF5F2FA);
  static const Color textMuted = Color(0xFFABA4BC);
  static const Color textFaint = Color(0xFF6F6880);

  // Brand material
  static const Color pink = Color(0xFFFF86C8);
  static const Color magenta = Color(0xFFE53FD3);
  static const Color violet = Color(0xFF8B4DFF);
  static const Color blue = Color(0xFF4C7BFF);
  static const Color cyan = Color(0xFF8FE3FF);
  static const Color deep = Color(0xFF1B0A52);

  // Semantic
  static const Color primary = Color(0xFFB04CF5);
  static const Color success = Color(0xFF3DDC97);
  static const Color warning = Color(0xFFFFC56B);
  static const Color danger = Color(0xFFFF5C7A);

  /// The brand material as a diagonal gradient.
  static const LinearGradient brand = LinearGradient(
    begin: Alignment(-0.8, -1),
    end: Alignment(0.8, 1),
    colors: [pink, magenta, violet, blue],
    stops: [0, 0.36, 0.7, 1],
  );

  /// A horizontal version for bars and progress.
  static const LinearGradient brandHorizontal = LinearGradient(
    colors: [magenta, violet, blue],
  );

  /// Soft ambient aura used behind heroes and empty states.
  static RadialGradient aura({double opacity = 0.35}) => RadialGradient(
        colors: [
          magenta.withValues(alpha: opacity),
          violet.withValues(alpha: opacity * 0.55),
          const Color(0x00000000),
        ],
        stops: const [0, 0.45, 1],
      );
}
