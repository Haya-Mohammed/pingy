import 'package:flutter/material.dart';

import '../settings_color.dart';

class SnoozeOption extends StatelessWidget {
  const SnoozeOption({
    super.key,
    required this.minutes,
    required this.unit,
    required this.selected,
    required this.onTap,
  });

  final int minutes;
  final String unit;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(18);
    final color = selected ? scheme.primary : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: '$minutes $unit',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected
              ? settingsColorWithOpacity(scheme.primary, 0.14)
              : Colors.transparent,
          border: Border.all(
            color: selected
                ? scheme.primary
                : settingsColorWithOpacity(scheme.onSurface, 0.08),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$minutes',
                    style: text.titleLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                  Text(unit, style: text.labelMedium?.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
