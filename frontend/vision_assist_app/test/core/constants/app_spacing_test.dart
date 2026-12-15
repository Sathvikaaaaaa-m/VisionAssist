import 'package:flutter_test/flutter_test.dart';
import 'package:vision_assist_app/core/constants/app_spacing.dart';

void main() {
  group('AppSpacing', () {
    test('spacing values increase consistently', () {
      expect(AppSpacing.xs, greaterThan(0));
      expect(AppSpacing.sm, greaterThan(AppSpacing.xs));
      expect(AppSpacing.md, greaterThan(AppSpacing.sm));
      expect(AppSpacing.lg, greaterThan(AppSpacing.md));
      expect(AppSpacing.xl, greaterThan(AppSpacing.lg));
    });

    test('touch targets meet accessibility requirements', () {
      expect(AppSpacing.minTouchTargetSize, greaterThanOrEqualTo(48.0));
      expect(
        AppSpacing.buttonHeight,
        greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
      );
    });

    test('screen padding values are positive', () {
      expect(AppSpacing.screenHorizontalPadding, greaterThan(0));
      expect(AppSpacing.screenVerticalPadding, greaterThan(0));
    });

    test('border radii are non-negative', () {
      expect(AppSpacing.cardBorderRadius, greaterThanOrEqualTo(0));
      expect(AppSpacing.buttonBorderRadius, greaterThanOrEqualTo(0));
    });

    test('maximum content width is positive', () {
      expect(AppSpacing.maxContentWidth, greaterThan(0));
    });
  });
}
