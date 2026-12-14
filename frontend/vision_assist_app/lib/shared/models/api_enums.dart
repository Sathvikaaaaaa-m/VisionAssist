/// Helper for safe JSON enum parsing without crashing or misrepresenting values.
T parseApiEnum<T extends Enum>(
  Object? raw,
  List<T> values,
  String Function(T) jsonValueOf,
  T unknownValue, {
  required String fieldName,
}) {
  if (raw is! String) {
    throw FormatException(
      'Expected string for $fieldName, got ${raw.runtimeType}.',
    );
  }
  for (final value in values) {
    if (value != unknownValue && jsonValueOf(value) == raw) {
      return value;
    }
  }
  return unknownValue;
}

/// Relative depth category assigned to a detected object.
enum RelativeDepthCategory {
  near('near'),
  middle('middle'),
  far('far'),
  unknown('unknown');

  const RelativeDepthCategory(this.jsonValue);

  factory RelativeDepthCategory.fromJson(Object? value) {
    return parseApiEnum(
      value,
      RelativeDepthCategory.values,
      (v) => v.jsonValue,
      RelativeDepthCategory.unknown,
      fieldName: 'RelativeDepthCategory',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Execution status of an individual backend AI module.
enum ModuleRunStatus {
  success('success'),
  disabled('disabled'),
  error('error'),
  unknown('unknown');

  const ModuleRunStatus(this.jsonValue);

  factory ModuleRunStatus.fromJson(Object? value) {
    return parseApiEnum(
      value,
      ModuleRunStatus.values,
      (v) => v.jsonValue,
      ModuleRunStatus.unknown,
      fieldName: 'ModuleRunStatus',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Overall analysis pipeline status returned by `POST /analyze`.
enum AnalyzeOverallStatus {
  success('success'),
  partialSuccess('partial_success'),
  error('error'),
  unknown('unknown');

  const AnalyzeOverallStatus(this.jsonValue);

  factory AnalyzeOverallStatus.fromJson(Object? value) {
    return parseApiEnum(
      value,
      AnalyzeOverallStatus.values,
      (v) => v.jsonValue,
      AnalyzeOverallStatus.unknown,
      fieldName: 'AnalyzeOverallStatus',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Method used by Context Fusion to associate OCR text with an object.
enum TextAssociationMethod {
  containment('containment'),
  overlap('overlap'),
  unknown('unknown');

  const TextAssociationMethod(this.jsonValue);

  factory TextAssociationMethod.fromJson(Object? value) {
    return parseApiEnum(
      value,
      TextAssociationMethod.values,
      (v) => v.jsonValue,
      TextAssociationMethod.unknown,
      fieldName: 'TextAssociationMethod',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Deterministic geometric or relative-depth relation between two objects.
enum SpatialRelationType {
  leftOf('left_of'),
  above('above'),
  overlapping('overlapping'),
  closerThan('closer_than'),
  unknown('unknown');

  const SpatialRelationType(this.jsonValue);

  factory SpatialRelationType.fromJson(Object? value) {
    return parseApiEnum(
      value,
      SpatialRelationType.values,
      (v) => v.jsonValue,
      SpatialRelationType.unknown,
      fieldName: 'SpatialRelationType',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Horizontal image-frame third for a detected object.
enum HorizontalPosition {
  left('left'),
  center('center'),
  right('right'),
  unknown('unknown');

  const HorizontalPosition(this.jsonValue);

  factory HorizontalPosition.fromJson(Object? value) {
    return parseApiEnum(
      value,
      HorizontalPosition.values,
      (v) => v.jsonValue,
      HorizontalPosition.unknown,
      fieldName: 'HorizontalPosition',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Vertical image-frame third for a detected object.
enum VerticalPosition {
  top('top'),
  middle('middle'),
  bottom('bottom'),
  unknown('unknown');

  const VerticalPosition(this.jsonValue);

  factory VerticalPosition.fromJson(Object? value) {
    return parseApiEnum(
      value,
      VerticalPosition.values,
      (v) => v.jsonValue,
      VerticalPosition.unknown,
      fieldName: 'VerticalPosition',
    );
  }

  final String jsonValue;

  bool get isUnknown => this == unknown;

  String toJson() => jsonValue;
}

/// Internal JSON parsing helpers shared across models.
double parseRequiredDouble(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is! num) {
    throw FormatException(
      'Expected numeric field "$key", got ${raw.runtimeType}.',
    );
  }
  return raw.toDouble();
}

double? parseNullableDouble(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw == null) {
    return null;
  }
  if (raw is! num) {
    throw FormatException(
      'Expected nullable numeric field "$key", got ${raw.runtimeType}.',
    );
  }
  return raw.toDouble();
}

int parseRequiredInt(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is! num) {
    throw FormatException(
      'Expected integer field "$key", got ${raw.runtimeType}.',
    );
  }
  return raw.toInt();
}

String parseRequiredString(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is! String) {
    throw FormatException(
      'Expected string field "$key", got ${raw.runtimeType}.',
    );
  }
  return raw;
}

String? parseNullableString(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw == null) {
    return null;
  }
  if (raw is! String) {
    throw FormatException(
      'Expected nullable string field "$key", got ${raw.runtimeType}.',
    );
  }
  return raw;
}

Map<String, dynamic> parseRequiredMap(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  throw FormatException(
    'Expected object field "$key", got ${raw.runtimeType}.',
  );
}

Map<String, dynamic>? parseNullableMap(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw == null) {
    return null;
  }
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  throw FormatException(
    'Expected nullable object field "$key", got ${raw.runtimeType}.',
  );
}

List<T> parseObjectList<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) itemParser,
) {
  final raw = json[key];
  if (raw == null) {
    return const [];
  }
  if (raw is! List) {
    throw FormatException(
      'Expected list field "$key", got ${raw.runtimeType}.',
    );
  }
  return List<T>.unmodifiable(
    raw.map((item) {
      if (item is Map<String, dynamic>) {
        return itemParser(item);
      }
      if (item is Map) {
        return itemParser(Map<String, dynamic>.from(item));
      }
      throw FormatException(
        'Expected object element in "$key", got ${item.runtimeType}.',
      );
    }),
  );
}

bool listsEqual<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool mapsEqual<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
