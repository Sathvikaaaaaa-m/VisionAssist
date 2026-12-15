import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import 'action_button_content.dart';

/// Accessible primary Material 3 action button wrapping [FilledButton].
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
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

    return AccessibleButtonWrapper(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      loadingSemanticLabel: loadingSemanticLabel,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonBorderRadius),
          ),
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
