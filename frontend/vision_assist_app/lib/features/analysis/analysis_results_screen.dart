import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../shared/models/analyze_response.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/app_section_card.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/image_preview_container.dart';
import '../../shared/widgets/primary_action_button.dart';
import '../../shared/widgets/secondary_action_button.dart';
import 'providers/speech_controller.dart';
import 'scene_summary.dart';

/// Presents a complete or partial analysis with optional spoken output.
class AnalysisResultsScreen extends ConsumerStatefulWidget {
  const AnalysisResultsScreen({
    super.key,
    required this.response,
    this.imagePath,
    this.onAnalyzeAnother,
    required this.onExit,
    this.exitLabel = 'Go Home',
  });

  final AnalyzeResponse response;
  final String? imagePath;
  final VoidCallback? onAnalyzeAnother;
  final VoidCallback onExit;
  final String exitLabel;

  @override
  ConsumerState<AnalysisResultsScreen> createState() =>
      _AnalysisResultsScreenState();
}

class _AnalysisResultsScreenState extends ConsumerState<AnalysisResultsScreen> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: () => unawaited(ref.read(speechProvider.notifier).stop()),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = SceneSummary.fromResponse(widget.response);
    const gap = SizedBox(height: AppSpacing.md);

    return AppScaffold(
      title: 'Analysis Results',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionCard(
            title: 'Scene description',
            icon: Icons.description_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    summary.description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                gap,
                _SpeechControls(
                  target: SpeechTarget.description,
                  text: summary.description,
                  idleLabel: 'Play Description',
                  replayLabel: 'Replay Description',
                  stopHint: 'Stops reading the description',
                ),
              ],
            ),
          ),
          gap,
          if (summary.notices.isNotEmpty) ...[
            AppSectionCard(
              title: 'Some details are missing',
              icon: Icons.info_outline,
              child: _TextList(summary.notices),
            ),
            gap,
          ],
          if (summary.isEmpty) ...[
            const EmptyStateView(
              title: 'Nothing was recognized',
              description:
                  'Try another photo with more light or a closer view.',
              icon: Icons.image_search_outlined,
            ),
            gap,
          ],
          if (summary.objects.isNotEmpty) ...[
            AppSectionCard(
              title: 'Objects (${summary.objects.length})',
              icon: Icons.category_outlined,
              child: _ObjectList(summary.objects),
            ),
            gap,
          ],
          if (summary.texts.isNotEmpty) ...[
            AppSectionCard(
              title: 'Text in the image',
              icon: Icons.text_fields,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TextList(summary.texts),
                  if (summary.readableText case final readableText?) ...[
                    gap,
                    _SpeechControls(
                      target: SpeechTarget.ocrText,
                      text: readableText,
                      idleLabel: 'Read Text',
                      replayLabel: 'Read Text Again',
                      stopHint: 'Stops reading the text in the image',
                    ),
                  ],
                ],
              ),
            ),
            gap,
          ],
          if (summary.depth case final depth?) ...[
            AppSectionCard(
              title: 'Relative depth',
              subtitle:
                  'Compares areas within this image. It does not measure real '
                  'distance.',
              icon: Icons.layers_outlined,
              child: Text(depth),
            ),
            gap,
          ],
          ImagePreviewContainer(
            imagePath: widget.imagePath,
            semanticLabel: 'Analyzed image',
            placeholderText: 'Original image not available on this device.',
            errorText:
                'Saved image file is no longer available on this device.',
          ),
          gap,
          const Text(
            'AI results can be wrong. Do not rely on them for safety.',
            textAlign: TextAlign.center,
          ),
          gap,
          if (widget.onAnalyzeAnother case final onAnalyzeAnother?) ...[
            PrimaryActionButton(
              label: 'Analyze Another Image',
              icon: Icons.refresh,
              onPressed: onAnalyzeAnother,
            ),
            gap,
          ],
          SecondaryActionButton(
            label: widget.exitLabel,
            icon: widget.onAnalyzeAnother == null
                ? Icons.arrow_back
                : Icons.home_outlined,
            onPressed: widget.onExit,
          ),
        ],
      ),
    );
  }
}

class _SpeechControls extends ConsumerWidget {
  const _SpeechControls({
    required this.target,
    required this.text,
    required this.idleLabel,
    required this.replayLabel,
    required this.stopHint,
  });

  final SpeechTarget target;
  final String text;
  final String idleLabel;
  final String replayLabel;
  final String stopHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speech = ref.watch(speechProvider);
    final controller = ref.read(speechProvider.notifier);
    final isCurrentTarget = speech.isFor(target);
    final status = isCurrentTarget ? speech.status : SpeechStatus.idle;
    final isActiveHere = isCurrentTarget && speech.isActive;

    if (status == SpeechStatus.failed) {
      return ErrorStateView(
        title: 'Speech problem',
        message: speech.errorMessage ?? '',
        onRetry: () => controller.play(text, target: target),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      );
    }

    final (label, icon, onPressed) = switch (status) {
      SpeechStatus.speaking => ('Pause', Icons.pause, controller.pause),
      SpeechStatus.paused => ('Resume', Icons.play_arrow, controller.resume),
      SpeechStatus.finished => (
        replayLabel,
        Icons.replay,
        () => controller.play(text, target: target),
      ),
      _ => (
        idleLabel,
        Icons.volume_up_outlined,
        () => controller.play(text, target: target),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryActionButton(
          label: label,
          icon: icon,
          isLoading: status == SpeechStatus.starting,
          loadingSemanticLabel: 'Starting speech',
          onPressed: onPressed,
        ),
        if (isActiveHere) ...[
          const SizedBox(height: AppSpacing.sm),
          SecondaryActionButton(
            label: 'Start Again',
            icon: Icons.replay,
            onPressed: status == SpeechStatus.starting
                ? null
                : () => controller.play(text, target: target),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryActionButton(
            label: 'Stop',
            icon: Icons.stop,
            semanticHint: stopHint,
            onPressed: controller.stop,
          ),
        ],
      ],
    );
  }
}

class _ObjectList extends StatelessWidget {
  const _ObjectList(this.objects);

  final List<SceneObject> objects;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in objects)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label, style: theme.textTheme.titleSmall),
                  Text(
                    item.details,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TextList extends StatelessWidget {
  const _TextList(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(item),
          ),
      ],
    );
  }
}
