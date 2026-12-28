import 'package:flutter/material.dart';

abstract final class AdikaColors {
  static const brandNavy = Color(0xff10253f),
      brandNavyLight = Color(0xff1b3a5c),
      brandTeal = Color(0xff009999),
      brandTealDark = Color(0xff007a7a),
      brandMintSurface = Color(0xffe6f7f5),
      surfaceBg = Color(0xfff8fafc),
      surfaceCard = Colors.white,
      borderSubtle = Color(0xffe2e8f0),
      textPrimary = Color(0xff0f172a),
      textSecondary = Color(0xff64748b),
      darkBg = Color(0xff0b1523),
      darkCard = Color(0xff132238),
      darkText = Color(0xfff1f5f9),
      darkTeal = Color(0xff14b8a6);
}

enum Tone { success, warning, review, info, danger }

typedef InkPair = ({Color bg, Color fg});

class StatusColorScheme extends ThemeExtension<StatusColorScheme> {
  const StatusColorScheme(this.dark);
  final bool dark;
  InkPair operator [](Tone tone) {
    final (bg, fg) = switch (tone) {
      Tone.success => (AdikaColors.brandMintSurface, const Color(0xff0f766e)),
      Tone.warning => (const Color(0xfffef3c7), const Color(0xff964308)),
      Tone.review => (const Color(0xffffedd5), const Color(0xffaf360a)),
      Tone.info => (const Color(0xffdbeafe), const Color(0xff1d4ed8)),
      Tone.danger => (const Color(0xfffee2e2), const Color(0xffb91c1c)),
    };
    return dark
        ? (
            bg: Color.alphaBlend(
              fg.withValues(alpha: .36),
              AdikaColors.darkCard,
            ),
            fg: bg,
          )
        : (bg: bg, fg: fg);
  }

  @override
  StatusColorScheme copyWith({bool? dark}) =>
      StatusColorScheme(dark ?? this.dark);
  @override
  StatusColorScheme lerp(StatusColorScheme? other, double t) =>
      t < .5 ? this : other ?? this;
}
