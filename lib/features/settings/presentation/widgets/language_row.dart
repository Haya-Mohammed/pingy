import 'package:flutter/material.dart';

// Todo: refactor, it's in every widget in the settings screen
Color _a(Color color, double opacity) => color.withAlpha((opacity * 255).round());

class LanguageRow extends StatelessWidget {
  const LanguageRow({required this.name, required this.selected, required this.onTap});

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: selected ? FontWeight.w800 : FontWeight.w600),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? scheme.primary : _a(scheme.onSurface, 0.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
