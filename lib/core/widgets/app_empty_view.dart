import 'package:remindme_app/core/config/extensions/theme_extension.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:flutter/material.dart';

import 'glass_surface.dart';

class AppEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  const AppEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GlassSurface(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: context.colors.primaryMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 40, color: context.colors.primary),
                ),
                SizedBox(height: AppSpacing.lg),
                Text(
                  title,
                  style: context.textTheme.headlineMedium!,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppSpacing.sm),
                Text(
                  subtitle,
                  style: context.textTheme.bodyMedium!.copyWith(
                    color: context.colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(width: double.infinity, child: action!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
