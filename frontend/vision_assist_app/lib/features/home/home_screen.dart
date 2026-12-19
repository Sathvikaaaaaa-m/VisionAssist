import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/app_section_card.dart';
import '../../shared/widgets/primary_action_button.dart';
import '../../shared/widgets/secondary_action_button.dart';

/// Accessible home screen action hub for VisionAssist.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onNavigate, this.availableRoutes});

  /// Optional navigation callback invoked with an [AppRoutes] path when an
  /// action is selected. When `null`, displays placeholder feedback safely.
  final ValueChanged<String>? onNavigate;

  /// Routes that [onNavigate] can open. Any other route shows placeholder
  /// feedback. When `null`, every route is passed to [onNavigate].
  final Set<String>? availableRoutes;

  static const Map<String, String> _placeholderMessages = <String, String>{
    AppRoutes.camera: 'Camera analysis will be available in a future update.',
    AppRoutes.liveAssistance:
        'Live assistance will be available in a future update.',
    AppRoutes.gallery:
        'Gallery image selection will be available in a future update.',
    AppRoutes.history: 'Analysis history will be available in a future update.',
    AppRoutes.settings: 'Settings will be available in a future update.',
  };

  void _handleRouteAction(BuildContext context, String route) {
    final isAvailable = availableRoutes?.contains(route) ?? true;
    if (onNavigate != null && isAvailable) {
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
          container: true,
          button: true,
          enabled: true,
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
                  label: 'Start Live Assistance',
                  icon: Icons.videocam_outlined,
                  semanticHint: 'Opens periodic live camera assistance',
                  onPressed: () =>
                      _handleRouteAction(context, AppRoutes.liveAssistance),
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryActionButton(
                  label: 'Choose from Gallery',
                  icon: Icons.photo_library_outlined,
                  semanticHint: 'Select an existing image from your device',
                  onPressed: () =>
                      _handleRouteAction(context, AppRoutes.gallery),
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryActionButton(
                  label: 'Analysis History',
                  icon: Icons.history,
                  semanticHint: 'Opens previously saved scene analysis results',
                  onPressed: () =>
                      _handleRouteAction(context, AppRoutes.history),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
