import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Raios concêntricos (squircle). Regra: R_externo = R_interno + padding.
class Radii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24; // cartões (rounded-3xl)
  static const double xxl = 28; // diálogos e folhas
  static const double pill = 999;

  /// Raio interno de um elemento dentro de um container com [outer] e [padding].
  static double inner(double outer, double padding) =>
      (outer - padding).clamp(4.0, outer);
}

/// Espaçamento em grade de 4 pt, com respiro generoso.
class Gaps {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// Margem lateral padrão das telas.
  static const double screen = 20;

  /// Espaço reservado no fim das listas para a barra de abas flutuante.
  static const double tabBarClearance = 112;
}

/// Física de mola calibrada (equivale a stiffness 380, damping 30, mass 1).
class Springs {
  static const SpringDescription snappy =
      SpringDescription(mass: 1, stiffness: 380, damping: 30);
  static const SpringDescription gentle =
      SpringDescription(mass: 1, stiffness: 220, damping: 26);
  static const SpringDescription bouncy =
      SpringDescription(mass: 1, stiffness: 300, damping: 18);
}

/// Curva baseada em mola, para usar em animações implícitas (AnimatedX).
class SpringCurve extends Curve {
  const SpringCurve([this.spring = Springs.snappy]);

  final SpringDescription spring;

  @override
  double transformInternal(double t) {
    // Simula 0 → 1 e normaliza o tempo para a duração útil da mola.
    final sim = SpringSimulation(spring, 0, 1, 0);
    const settle = 0.6; // segundos até assentar (aprox. para as molas acima)
    return sim.x(t * settle);
  }
}

class Motion {
  static const Duration fast = Duration(milliseconds: 220);
  static const Duration medium = Duration(milliseconds: 380);
  static const Duration slow = Duration(milliseconds: 520);

  static const Curve spring = SpringCurve(Springs.snappy);
  static const Curve springGentle = SpringCurve(Springs.gentle);
  static const Curve springBouncy = SpringCurve(Springs.bouncy);

  /// Escala ao pressionar (whileTap scale 0.97).
  static const double pressScale = 0.97;
}

/// Números com largura fixa (relógios, contadores).
const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

/// Superfícies de vidro: valores claros e escuros.
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({
    required this.fill,
    required this.fillStrong,
    required this.border,
    required this.highlight,
    required this.shadow,
    required this.blurSigma,
    required this.ambientA,
    required this.ambientB,
  });

  /// Preenchimento dos cartões (vidro simulado, sem desfoque).
  final Color fill;

  /// Preenchimento das superfícies com desfoque real (abas, diálogos, folhas).
  final Color fillStrong;

  /// Borda especular de 1 px.
  final Color border;

  /// Reflexo interno no topo.
  final Color highlight;

  /// Sombra ambiente difusa.
  final Color shadow;

  final double blurSigma;

  /// Cores do fundo ambiente (gradiente suave atrás das abas).
  final Color ambientA;
  final Color ambientB;

  static GlassTokens light(Color accent) => GlassTokens(
        fill: Colors.white.withValues(alpha: 0.78),
        fillStrong: Colors.white.withValues(alpha: 0.72),
        border: Colors.white.withValues(alpha: 0.85),
        highlight: Colors.white.withValues(alpha: 0.9),
        shadow: const Color(0xFF0B1220).withValues(alpha: 0.07),
        blurSigma: 24,
        ambientA: accent.withValues(alpha: 0.16),
        ambientB: const Color(0xFF7FA6FF).withValues(alpha: 0.12),
      );

  static GlassTokens dark(Color accent) => GlassTokens(
        fill: const Color(0xFF1C1C21).withValues(alpha: 0.78),
        fillStrong: const Color(0xFF18181B).withValues(alpha: 0.66),
        border: Colors.white.withValues(alpha: 0.10),
        highlight: Colors.white.withValues(alpha: 0.16),
        shadow: Colors.black.withValues(alpha: 0.45),
        blurSigma: 28,
        ambientA: accent.withValues(alpha: 0.20),
        ambientB: const Color(0xFF3B5BDB).withValues(alpha: 0.14),
      );

  @override
  GlassTokens copyWith({
    Color? fill,
    Color? fillStrong,
    Color? border,
    Color? highlight,
    Color? shadow,
    double? blurSigma,
    Color? ambientA,
    Color? ambientB,
  }) =>
      GlassTokens(
        fill: fill ?? this.fill,
        fillStrong: fillStrong ?? this.fillStrong,
        border: border ?? this.border,
        highlight: highlight ?? this.highlight,
        shadow: shadow ?? this.shadow,
        blurSigma: blurSigma ?? this.blurSigma,
        ambientA: ambientA ?? this.ambientA,
        ambientB: ambientB ?? this.ambientB,
      );

  @override
  GlassTokens lerp(GlassTokens? other, double t) {
    if (other == null) return this;
    return GlassTokens(
      fill: Color.lerp(fill, other.fill, t)!,
      fillStrong: Color.lerp(fillStrong, other.fillStrong, t)!,
      border: Color.lerp(border, other.border, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      blurSigma: blurSigma + (other.blurSigma - blurSigma) * t,
      ambientA: Color.lerp(ambientA, other.ambientA, t)!,
      ambientB: Color.lerp(ambientB, other.ambientB, t)!,
    );
  }
}

extension GlassContext on BuildContext {
  GlassTokens get glass =>
      Theme.of(this).extension<GlassTokens>() ??
      GlassTokens.light(Theme.of(this).colorScheme.primary);
}
