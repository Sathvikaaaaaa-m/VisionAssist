import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';

/// Shared visual content for [PrimaryActionButton] and [SecondaryActionButton].
class ActionButtonContent extends StatelessWidget {
  const ActionButtonContent({
    super.key,
    required this.label,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final Widget? leadingWidget;
    if (isLoading) {
      leadingWidget = const SizedBox(
        width: 20.0,
        height: 20.0,
        child: CircularProgressIndicator(strokeWidth: 2.2),
      );
    } else if (icon != null) {
      leadingWidget = Icon(icon);
    } else {
      leadingWidget = null;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingWidget != null) ...[
          leadingWidget,
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
  }
}

/// Shared accessible semantics and minimum touch-target wrapper for action buttons.
class AccessibleButtonWrapper extends StatelessWidget {
  const AccessibleButtonWrapper({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isLoading,
    this.semanticLabel,
    this.semanticHint,
    this.loadingSemanticLabel,
    required this.child,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final String? semanticLabel;
  final String? semanticHint;
  final String? loadingSemanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final enabled = effectiveOnPressed != null;
    final effectiveLabel = isLoading
        ? (loadingSemanticLabel ?? '$label, loading')
        : (semanticLabel ?? label);

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: effectiveLabel,
      hint: semanticHint,
      onTap: effectiveOnPressed,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTargetSize,
        ),
        child: child,
      ),
    );
  }
}
