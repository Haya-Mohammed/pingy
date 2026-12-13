import 'dart:async';

import 'package:flutter/material.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/theme/motion.dart';
import 'package:remindme_app/core/widgets/glass_backdrop.dart';

/// A short visual introduction while the home screen loads underneath it.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  Timer? _timer;
  bool _visible = true;
  bool _mountedOverlay = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_mountedOverlay)
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: AppMotion.resolve(context, AppMotion.slow),
              onEnd: () {
                if (!_visible && mounted) {
                  setState(() => _mountedOverlay = false);
                }
              },
              child: AbsorbPointer(
                child: ColoredBox(
                  color: theme.colorScheme.surface,
                  child: GlassBackdrop(
                    child: SafeArea(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/app_logo.webp',
                              width: 176,
                              height: 176,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.text.app_name,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.text.reminders,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
