import 'package:material_ui/material_ui.dart';

/// Immutable content model for a single step in the VisionAssist onboarding flow.
class OnboardingStep {
  const OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.description,
    required this.highlights,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String description;
  final List<String> highlights;
}

/// Ordered onboarding steps introducing modes, TalkBack voice UX, safety limits,
/// and in-context camera permissions.
const List<OnboardingStep> visionAssistOnboardingSteps = <OnboardingStep>[
  OnboardingStep(
    title: 'Welcome to VisionAssist',
    subtitle: 'AI visual assistance at your pace',
    icon: Icons.visibility_outlined,
    description:
        'VisionAssist analyzes photos from your camera or gallery and speaks '
        'clear descriptions of objects, text, and relative depth.',
    highlights: <String>[
      'Camera Analysis: Take a photo to hear objects, visible text, and a scene description.',
      'Live Assistance: Start periodic sampled camera updates while looking around.',
      'Gallery Analysis: Choose an existing image from your device anytime.',
    ],
  ),
  OnboardingStep(
    title: 'Voice & TalkBack Guidance',
    subtitle: 'Spoken descriptions designed for screen readers',
    icon: Icons.record_voice_over_outlined,
    description:
        'Speech controls stay predictable and avoid talking over TalkBack while '
        'you navigate.',
    highlights: <String>[
      'Use Play, Pause, and Stop on Analysis Results to hear scene descriptions.',
      'Use Read Text separately when you want recognized text read aloud.',
      'Customize voice, speech rate, pitch, volume, and TalkBack audio focus in Settings.',
    ],
  ),
  OnboardingStep(
    title: 'Safety & Accuracy Limits',
    subtitle: 'Important limitations to keep in mind',
    icon: Icons.health_and_safety_outlined,
    description:
        'AI scene descriptions, object labels, and text recognition can make '
        'mistakes or miss details in difficult lighting or motion.',
    highlights: <String>[
      'Relative depth only compares near, middle, and far areas within an image.',
      'It does not measure real physical distance in meters or feet.',
      'Never rely on VisionAssist for obstacle avoidance, navigation, or safety; always use your primary mobility aid.',
    ],
  ),
  OnboardingStep(
    title: 'Camera Permission',
    subtitle: 'Requested only when you use the camera',
    icon: Icons.camera_alt_outlined,
    description:
        'VisionAssist only asks for Android camera permission when you open '
        'Camera Analysis or Live Assistance — never upfront at launch.',
    highlights: <String>[
      'Camera access is used solely to capture photos or periodic frames for analysis.',
      'Selected images are sent to your configured VisionAssist server to generate results.',
      'If you decline camera permission, Gallery Analysis still works without it.',
    ],
  ),
];
