import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import 'action_button_content.dart';

/// Accessible secondary Material 3 action button wrapping [OutlinedButton].
class SecondaryActionButton extends StatelessWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.semanticLabel,
    this.semanticHint,
    this.loadingSemanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final String? semanticLabel;
  final String? semanticHint;
  final String? loadingSemanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final colorScheme = Theme.of(context).colorScheme;

    return AccessibleButtonWrapper(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      loadingSemanticLabel: loadingSemanticLabel,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          side: BorderSide(
            color: effectiveOnPressed != null
                ? colorScheme.onSurfaceVariant
                : colorScheme.outline.withValues(alpha: 0.4),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonBorderRadius),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        onPressed: effectiveOnPressed,
        child: ActionButtonContent(
          label: label,
          icon: icon,
          isLoading: isLoading,
        ),
      ),
    );
  }
}
