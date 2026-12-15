import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';

/// Reusable, accessible container for previewing a local captured or selected image.
class ImagePreviewContainer extends StatelessWidget {
  const ImagePreviewContainer({
    super.key,
    this.imagePath,
    this.semanticLabel,
    this.placeholder,
    this.placeholderText = 'No image selected',
    this.errorText = 'Unable to load image preview',
    this.fit = BoxFit.contain,
    this.aspectRatio = 4 / 3,
  }) : assert(aspectRatio > 0, 'aspectRatio must be greater than zero');

  /// Local filesystem path to the image to preview, or `null` for placeholder.
  final String? imagePath;

  /// Accessible description announced when an image preview is displayed.
  final String? semanticLabel;

  /// Optional custom widget shown when [imagePath] is `null` or blank.
  final Widget? placeholder;

  /// Default accessible message shown when [placeholder] is omitted.
  final String placeholderText;

  /// Accessible fallback message shown when image loading or decoding fails.
  final String errorText;

  /// How the preview image is inscribed into the container bounds.
  final BoxFit fit;

  /// Aspect ratio of the preview container frame.
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmedPath = imagePath?.trim();
    final hasImage = trimmedPath != null && trimmedPath.isNotEmpty;
    final effectiveSemanticLabel =
        (semanticLabel != null && semanticLabel!.trim().isNotEmpty)
        ? semanticLabel!
        : 'Selected image preview';

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
        side: BorderSide(color: colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: hasImage
            ? Image.file(
                File(trimmedPath),
                fit: fit,
                width: double.infinity,
                height: double.infinity,
                excludeFromSemantics: true,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  return Semantics(
                    container: true,
                    image: true,
                    label: effectiveSemanticLabel,
                    child: child,
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return _PreviewStateFallback(
                    icon: Icons.broken_image_outlined,
                    iconColor: colorScheme.error,
                    message: errorText,
                  );
                },
              )
            : (placeholder ??
                  _PreviewStateFallback(
                    icon: Icons.image_outlined,
                    iconColor: colorScheme.onSurfaceVariant,
                    message: placeholderText,
                  )),
      ),
    );
  }
}

class _PreviewStateFallback extends StatelessWidget {
  const _PreviewStateFallback({
    required this.icon,
    required this.iconColor,
    required this.message,
  });

  final IconData icon;
  final Color iconColor;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Semantics(
      container: true,
      label: message,
      child: ExcludeSemantics(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: AppSpacing.xl, color: iconColor),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
