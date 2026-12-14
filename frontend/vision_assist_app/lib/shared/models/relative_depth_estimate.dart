import 'api_enums.dart';

export 'api_enums.dart' show RelativeDepthCategory;

/// Normalized relative depth estimate for a detected object (not physical metres).
class RelativeDepthEstimate {
  const RelativeDepthEstimate({required this.value, required this.category});

  factory RelativeDepthEstimate.fromJson(Map<String, dynamic> json) {
    return RelativeDepthEstimate(
      value: parseRequiredDouble(json, 'value'),
      category: RelativeDepthCategory.fromJson(json['category']),
    );
  }

  final double value;
  final RelativeDepthCategory category;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'value': value, 'category': category.toJson()};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RelativeDepthEstimate &&
            runtimeType == other.runtimeType &&
            value == other.value &&
            category == other.category;
  }

  @override
  int get hashCode => Object.hash(value, category);
}
