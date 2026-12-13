import 'package:remindme_app/core/config/theme/themes.dart';
import 'package:flutter/material.dart';

class AppCard extends StatelessWidget {
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final BoxBorder? border;
  final double? borderRadius;
  final List<BoxShadow>? boxShadow;

  const AppCard({
    super.key,
    this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.onTap,
    this.color,
    this.border,
    this.borderColor,
    this.borderRadius,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? AppRadius.lg;
    final r = BorderRadius.circular(effectiveRadius);

    Widget content = child ?? const SizedBox.shrink();
    if (padding != null && padding != EdgeInsets.zero) {
      content = Padding(padding: padding!, child: content);
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: r, onTap: onTap, child: content),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? context.colors.surface,
        borderRadius: r,
        border:
            border ?? Border.all(color: borderColor ?? context.colors.border),
        boxShadow: boxShadow,
      ),
      child: content,
    );
  }
}
