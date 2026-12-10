import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

ShapeBorder squircle(double radius, {BorderSide side = BorderSide.none}) =>
    RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      side: side,
    );

/// Vidro com desfoque REAL (BackdropFilter). Use só em superfícies que flutuam
/// sobre o conteúdo: barra de abas, diálogos e folhas.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = Radii.xxl,
    this.borderRadius,
    this.padding,
    this.tint,
  });

  final Widget child;
  final double radius;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final g = context.glass;
    final br = borderRadius ?? BorderRadius.circular(radius);
    final shape = RoundedSuperellipseBorder(
      borderRadius: br,
      side: BorderSide(color: g.border, width: 1),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: br),
        shadows: [
          BoxShadow(color: g.shadow, blurRadius: 32, offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: g.blurSigma, sigmaY: g.blurSigma),
          child: DecoratedBox(
            decoration: ShapeDecoration(shape: shape, color: tint ?? g.fillStrong),
            position: DecorationPosition.background,
            child: _SpecularHighlight(
              shape: shape,
              color: g.highlight,
              child: padding == null ? child : Padding(padding: padding!, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reflexo interno no topo (inset 0 1px 0 rgba(255,255,255,.4)).
class _SpecularHighlight extends StatelessWidget {
  const _SpecularHighlight({
    required this.child,
    required this.shape,
    required this.color,
  });

  final Widget child;
  final ShapeBorder shape;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.035, 0.22],
          colors: [
            color.withValues(alpha: color.a * 0.55),
            color.withValues(alpha: color.a * 0.10),
            color.withValues(alpha: 0),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Cartão de vidro SIMULADO (sem desfoque): leve no tablet, ideal para listas.
/// Gradiente translúcido + borda especular + reflexo no topo + sombra difusa.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gaps.md),
    this.radius = Radii.xl,
    this.onTap,
    this.onLongPress,
    this.tint,
    this.margin,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Cor opcional que tinge o vidro (ex.: status), aplicada com baixa opacidade.
  final Color? tint;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final g = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? g.border, width: 1),
    );
    final base = g.fill;
    final top = tint == null
        ? base
        : Color.alphaBlend(tint!.withValues(alpha: isDark ? 0.20 : 0.12), base);
    final bottom = tint == null
        ? base.withValues(alpha: base.a * (isDark ? 0.92 : 0.86))
        : Color.alphaBlend(tint!.withValues(alpha: isDark ? 0.10 : 0.06), base);

    Widget card = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        shadows: [
          BoxShadow(color: g.shadow, blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: _SpecularHighlight(
        shape: shape,
        color: g.highlight,
        child: Padding(padding: padding, child: child),
      ),
    );

    if (onTap != null || onLongPress != null) {
      card = Pressable(onTap: onTap, onLongPress: onLongPress, child: card);
    }
    if (margin != null) card = Padding(padding: margin!, child: card);
    return card;
  }
}

/// Resposta tátil ao toque com física de mola (scale 0.97 → 1).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = Motion.pressScale,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  void _springTo(double target) {
    _c.animateWith(SpringSimulation(Springs.snappy, _c.value, target, _c.velocity));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _springTo(widget.scale) : null,
      onTapUp: enabled ? (_) => _springTo(1) : null,
      onTapCancel: enabled ? () => _springTo(1) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              _springTo(1);
              widget.onLongPress!();
            },
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.scale(scale: _c.value, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Fundo ambiente: gradiente suave que dá profundidade ao vidro.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final g = context.glass;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return DecoratedBox(
      decoration: BoxDecoration(color: bg),
      child: Stack(
        children: [
          Positioned(
            top: -160,
            left: -120,
            child: _Glow(color: g.ambientA, size: 420),
          ),
          Positioned(
            top: 120,
            right: -180,
            child: _Glow(color: g.ambientB, size: 460),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

/// Item da barra de abas.
class GlassTabItem {
  const GlassTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Barra de abas flutuante com desfoque real e indicador que desliza com mola.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
  });

  final List<GlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;

  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gaps.md, 0, Gaps.md, Gaps.xs),
        child: GlassSurface(
          radius: Radii.pill,
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, c) {
                const inset = 6.0;
                final w = (c.maxWidth - inset * 2) / items.length;
                return Stack(
                  children: [
                    // Indicador "morphing": desliza entre as abas com mola.
                    AnimatedPositioned(
                      duration: Motion.medium,
                      curve: Motion.springBouncy,
                      left: inset + w * currentIndex,
                      top: inset,
                      bottom: inset,
                      width: w,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: cs.primary.withValues(alpha: 0.16),
                          shape: RoundedSuperellipseBorder(
                            borderRadius:
                                BorderRadius.circular(height / 2 - inset),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: inset),
                        for (var i = 0; i < items.length; i++)
                          SizedBox(
                            width: w,
                            child: Semantics(
                              selected: i == currentIndex,
                              button: true,
                              label: items[i].label,
                              child: Pressable(
                                scale: 0.92,
                                onTap: () {
                                  if (i != currentIndex) onChanged(i);
                                },
                                child: _TabButton(
                                  item: items[i],
                                  selected: i == currentIndex,
                                  color: i == currentIndex
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                  style: text.labelSmall!,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.color,
    required this.style,
  });

  final GlassTabItem item;
  final bool selected;
  final Color color;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedScale(
          duration: Motion.medium,
          curve: Motion.springBouncy,
          scale: selected ? 1.1 : 1,
          child: Icon(selected ? item.selectedIcon : item.icon, color: color, size: 24),
        ),
        const SizedBox(height: 3),
        AnimatedDefaultTextStyle(
          duration: Motion.fast,
          style: style.copyWith(
            color: color,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
          child: Text(item.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
        ),
      ],
    );
  }
}

/// showDialog com desfoque real do fundo e entrada com mola.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final g = context.glass;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: Motion.medium,
    pageBuilder: (ctx, _, __) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      final t = Motion.spring.transform(anim.value);
      return BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: g.blurSigma * 0.5 * anim.value,
          sigmaY: g.blurSigma * 0.5 * anim.value,
        ),
        child: Opacity(
          opacity: anim.value.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
        ),
      );
    },
  );
}

/// showModalBottomSheet com vidro de desfoque real.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  ShapeBorder? shape,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    useSafeArea: isScrollControlled,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(Radii.xxl),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _GrabHandle(),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _GrabHandle extends StatelessWidget {
  const _GrabHandle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Container(
        width: 38,
        height: 5,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

/// Título de seção no estilo iOS (texto secundário, semibold).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, Gaps.lg, 4, Gaps.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Pílula de status (badge) translúcida.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.14),
        shape: StadiumBorder(
          side: BorderSide(color: color.withValues(alpha: 0.28), width: 0.8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 4)],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isDark ? Color.lerp(color, Colors.white, 0.35) : Color.lerp(color, Colors.black, 0.25),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
