import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';

/// Reusable, screen-reader-friendly loading state view for async feedback.
class LoadingStateView extends StatelessWidget {
  const LoadingStateView({
    super.key,
    this.message = 'Loading...',
    this.detail,
    this.semanticLabel,
    this.padding,
  });

  /// Primary loading status message shown beneath the progress indicator.
  final String message;

  /// Optional secondary hint or detail text shown below [message].
  final String? detail;

  /// Optional screen-reader override announced for the live region.
  final String? semanticLabel;

  /// Optional outer padding around the centered loading content.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final hasDetail = detail != null && detail!.trim().isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width: AppSpacing.xl,
                  height: AppSpacing.xl,
                  child: CircularProgressIndicator(
                    color: colorScheme.primary,
                    strokeWidth: 3.0,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                container: true,
                label: semanticLabel,
                child: ExcludeSemantics(
                  excluding: semanticLabel != null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (hasDetail) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          detail!,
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
            ],
          ),
        ),
      ),
    );
  }
}
