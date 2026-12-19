import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/providers/settings_providers.dart';
import 'live_capture_config_model.dart';

export 'live_capture_config_model.dart';

/// Provides timing, capture-resolution, and audio-focus configuration for
/// periodic live camera assistance, reacting to persisted [appSettingsProvider].
final liveCaptureConfigProvider = Provider<LiveCaptureConfig>((ref) {
  return ref.watch(
    appSettingsProvider.select((settings) => settings.toLiveCaptureConfig()),
  );
});
