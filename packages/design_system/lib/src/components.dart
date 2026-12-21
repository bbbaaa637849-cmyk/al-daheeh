import 'package:flutter/material.dart';

import 'tokens.dart';

/// Real progress values remain the caller's responsibility; this only paints them.
final class StudyGradientBar extends StatelessWidget {
  const StudyGradientBar({super.key, required this.value, this.height = 10});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = Theme.of(context).extension<StudyPalette>();
    return LayoutBuilder(builder: (context, constraints) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.outlineVariant,
          borderRadius: BorderRadius.circular(height),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: constraints.maxWidth * value.clamp(0.0, 1.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              palette?.cyan ?? StudyColors.cyan,
              palette?.turquoise ?? StudyColors.turquoise,
            ]),
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      );
    });
  }
}

/// Branded gradient surface used by the authentication and dashboard heroes.
final class StudyGradientPanel extends StatelessWidget {
  const StudyGradientPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(StudySpace.lg),
    this.minHeight,
    this.borderRadius = StudyRadius.hero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? minHeight;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = StudyPalette.of(context);
    return Container(
      constraints: BoxConstraints(minHeight: minHeight ?? 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [palette.heroStart, palette.heroEnd],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: palette.heroStart.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -46,
            end: -34,
            child: _Orb(
              size: 148,
              color: Colors.white.withValues(alpha: 0.09),
            ),
          ),
          PositionedDirectional(
            bottom: -54,
            start: -32,
            child: _Orb(
              size: 132,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

final class StudySectionHeader extends StatelessWidget {
  const StudySectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = StudyPalette.of(context);
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: palette.softCyan,
            borderRadius: BorderRadius.circular(StudyRadius.control),
          ),
          child: Icon(icon, color: palette.info),
        ),
        const SizedBox(width: StudySpace.sm),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

final class StudyTonalIcon extends StatelessWidget {
  const StudyTonalIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 48,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(StudyRadius.control),
        ),
        child: Icon(icon, color: color, size: size * 0.52),
      );
}

final class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
