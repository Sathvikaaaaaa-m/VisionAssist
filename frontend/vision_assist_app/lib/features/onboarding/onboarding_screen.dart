import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/app_section_card.dart';
import '../../shared/widgets/primary_action_button.dart';
import '../../shared/widgets/secondary_action_button.dart';
import '../settings/providers/settings_providers.dart';
import 'onboarding_step.dart';

/// Accessible multi-step first-run onboarding and permission guidance screen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.isReplay = false,
    required this.onComplete,
  });

  /// When `true`, opened from Settings to review the guide without resetting
  /// user preferences.
  final bool isReplay;

  /// Invoked after onboarding is completed, skipped, or closed.
  final VoidCallback onComplete;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const double _swipeVelocityThreshold = 250.0;

  int _stepIndex = 0;
  bool _isCompleting = false;

  int get _totalSteps => visionAssistOnboardingSteps.length;
  bool get _isFirstStep => _stepIndex == 0;
  bool get _isLastStep => _stepIndex >= _totalSteps - 1;

  void _nextStep() {
    if (_isLastStep || _isCompleting) return;
    setState(() {
      _stepIndex++;
    });
  }

  void _previousStep() {
    if (_isFirstStep || _isCompleting) return;
    setState(() {
      _stepIndex--;
    });
  }

  Future<void> _finish() async {
    if (_isCompleting) return;
    setState(() {
      _isCompleting = true;
    });
    try {
      if (!widget.isReplay) {
        await ref
            .read(appSettingsProvider.notifier)
            .setOnboardingCompleted(true);
      }
      if (mounted) {
        widget.onComplete();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCompleting = false;
        });
      }
    }
  }

  void _handleHorizontalSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity;
    if (velocity == null) return;
    if (velocity < -_swipeVelocityThreshold) {
      _nextStep();
    } else if (velocity > _swipeVelocityThreshold) {
      _previousStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = visionAssistOnboardingSteps[_stepIndex];
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final stepNumber = _stepIndex + 1;

    return AppScaffold(
      title: widget.isReplay ? 'Onboarding Guide' : 'Welcome',
      automaticallyImplyLeading: widget.isReplay,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            label: 'Step $stepNumber of $_totalSteps: ${step.title}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Step $stepNumber of $_totalSteps',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: stepNumber / _totalSteps,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(AppSpacing.xs),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: _handleHorizontalSwipe,
            child: AppSectionCard(
              icon: step.icon,
              title: step.title,
              subtitle: step.subtitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    step.description,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < step.highlights.length; i++) ...[
                    _HighlightRow(text: step.highlights[i]),
                    if (i < step.highlights.length - 1)
                      const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!_isLastStep) ...[
            PrimaryActionButton(
              label: 'Next',
              icon: Icons.arrow_forward,
              isLoading: _isCompleting,
              semanticHint:
                  'Continues to step ${stepNumber + 1} of $_totalSteps',
              onPressed: _nextStep,
            ),
            if (!_isFirstStep) ...[
              const SizedBox(height: AppSpacing.sm),
              SecondaryActionButton(
                label: 'Back',
                icon: Icons.arrow_back,
                semanticHint: 'Returns to step $_stepIndex of $_totalSteps',
                onPressed: _isCompleting ? null : _previousStep,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            SecondaryActionButton(
              label: widget.isReplay ? 'Close Guide' : 'Skip',
              icon: Icons.close,
              semanticHint: widget.isReplay
                  ? 'Closes the onboarding guide and returns to Settings'
                  : 'Skips the introduction and opens the home screen',
              onPressed: _isCompleting ? null : _finish,
            ),
          ] else ...[
            PrimaryActionButton(
              label: widget.isReplay ? 'Done' : 'Get Started',
              icon: Icons.check_circle_outline,
              isLoading: _isCompleting,
              loadingSemanticLabel: 'Finishing onboarding',
              semanticHint: widget.isReplay
                  ? 'Returns to the previous screen'
                  : 'Completes onboarding and opens the home screen',
              onPressed: _finish,
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryActionButton(
              label: 'Back',
              icon: Icons.arrow_back,
              semanticHint: 'Returns to step $_stepIndex of $_totalSteps',
              onPressed: _isCompleting ? null : _previousStep,
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(
              Icons.check_circle_outline,
              size: 18,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
