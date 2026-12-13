import 'package:flutter/material.dart';

Color _a(Color color, double opacity) =>
    color.withAlpha((opacity * 255).round());

/// Soft colored light behind the content. The glass panels blur this, which is
/// what makes the frosted effect visible, so put it behind any screen that
/// uses [GlassSurface].
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  Widget _blob(Color color, double size, double opacity) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [_a(color, opacity), _a(color, 0)]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(
                  _a(scheme.primary, dark ? 0.18 : 0.10),
                  scheme.surface,
                ),
                scheme.surface,
                Color.alphaBlend(
                  _a(scheme.tertiary, dark ? 0.14 : 0.08),
                  scheme.surface,
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          top: -90,
          end: -70,
          child: _blob(scheme.primary, 320, dark ? 0.50 : 0.38),
        ),
        PositionedDirectional(
          top: 280,
          start: -130,
          child: _blob(scheme.tertiary, 300, dark ? 0.40 : 0.30),
        ),
        PositionedDirectional(
          bottom: -110,
          end: -50,
          child: _blob(scheme.secondary, 280, dark ? 0.36 : 0.28),
        ),
        child,
      ],
    );
  }
}
