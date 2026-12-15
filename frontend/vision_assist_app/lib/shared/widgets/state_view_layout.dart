import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import 'primary_action_button.dart';

/// Shared accessible layout for centered empty and error state views.
class StateViewLayout extends StatelessWidget {
  const StateViewLayout({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.isActionLoading = false,
    this.liveRegion = false,
    this.semanticLabel,
    this.padding,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool isActionLoading;
  final bool liveRegion;
  final String? semanticLabel;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final hasTitle = title.trim().isNotEmpty;
    final hasMessage = message != null && message!.trim().isNotEmpty;
    final effectiveSemanticLabel =
        (semanticLabel != null && semanticLabel!.trim().isNotEmpty)
        ? semanticLabel!
        : null;

    return Center(
      child: SingleChildScrollView(
        padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                liveRegion: liveRegion,
                label: effectiveSemanticLabel,
                child: ExcludeSemantics(
                  excluding: effectiveSemanticLabel != null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: iconBackgroundColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            icon,
                            size: AppSpacing.xl,
                            color: iconColor,
                          ),
                        ),
                      ),
                      if (hasTitle) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                      if (hasMessage) ...[
                        SizedBox(
                          height: hasTitle ? AppSpacing.sm : AppSpacing.md,
                        ),
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (onAction != null && actionLabel != null) ...[
                const SizedBox(height: AppSpacing.lg),
                PrimaryActionButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  onPressed: onAction,
                  isLoading: isActionLoading,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
