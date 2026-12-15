import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/app_section_card.dart';
import '../../shared/widgets/primary_action_button.dart';
import '../../shared/widgets/secondary_action_button.dart';

/// Accessible home screen action hub for VisionAssist.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// Optional navigation callback invoked with an [AppRoutes] path when an
  /// action is selected. When `null`, displays placeholder feedback safely.
  final ValueChanged<String>? onNavigate;

  static const Map<String, String> _placeholderMessages = <String, String>{
    AppRoutes.camera: 'Camera analysis will be available in a future update.',
    AppRoutes.gallery:
        'Gallery image selection will be available in a future update.',
    AppRoutes.settings: 'Settings will be available in a future update.',
  };

  void _handleRouteAction(BuildContext context, String route) {
    if (onNavigate != null) {
      onNavigate!(route);
      return;
    }

    final message =
        _placeholderMessages[route] ??
        'This feature will be available in a future update.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return AppScaffold(
      title: 'VisionAssist',
      actions: [
        Semantics(
          button: true,
          label: 'Settings',
          hint: 'Opens application and speech settings',
          onTap: () => _handleRouteAction(context, AppRoutes.settings),
          excludeSemantics: true,
          child: IconButton(
            onPressed: () => _handleRouteAction(context, AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTargetSize,
              minHeight: AppSpacing.minTouchTargetSize,
            ),
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionCard(
            icon: Icons.visibility_outlined,
            title: 'AI Visual Assistance',
            subtitle: 'Understand your surroundings clearly',
            child: Text(
              'Capture a photo or choose an image from your device to hear '
              'detected objects, visible text, relative depth, and scene '
              'descriptions.',
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppSectionCard(
            title: 'Analyze a Scene',
            subtitle: 'Choose how you want to provide an image.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryActionButton(
                  label: 'Start Camera Analysis',
                  icon: Icons.camera_alt_outlined,
                  semanticHint: 'Opens camera capture for scene analysis',
                  onPressed: () =>
                      _handleRouteAction(context, AppRoutes.camera),
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryActionButton(
                  label: 'Choose from Gallery',
                  icon: Icons.photo_library_outlined,
                  semanticHint: 'Select an existing image from your device',
                  onPressed: () =>
                      _handleRouteAction(context, AppRoutes.gallery),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
