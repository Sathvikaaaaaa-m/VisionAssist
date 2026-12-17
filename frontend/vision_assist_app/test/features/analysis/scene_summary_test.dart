import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/features/analysis/scene_summary.dart';

import 'analysis_fixtures.dart';

void main() {
  SceneSummary summarize(Map<String, dynamic> json) =>
      SceneSummary.fromResponse(parse(json));

  test('summarizes a full backend response', () {
    final summary = summarize(successJson());

    expect(summary.description, startsWith('An electric transit bus'));
    expect(summary.objects.map((item) => item.label), ['Bus', 'Person']);
    expect(
      summary.objects.first.details,
      'At middle depth, in the center of the image, 94% confidence, text: EMT',
    );
    expect(
      summary.objects.last.details,
      'Relatively near, on the left of the image, 62% confidence',
    );
    expect(summary.texts, ['EMT']);
    expect(
      summary.depth,
      'Near areas: 18%. Middle areas: 36%. Far areas: 46%.',
    );
    expect(summary.notices, isEmpty);
    expect(summary.isEmpty, isFalse);
  });

  test('never presents relative depth as a physical distance', () {
    final summary = summarize(withModule(successJson(), 'vlm'));
    final text = [
      summary.description,
      summary.depth,
      for (final item in summary.objects) item.details,
    ].join(' ');

    expect(text, isNot(matches(RegExp(r'\b(m|cm|met(er|re)s?)\b'))));
    expect(text, isNot(contains('0.67')));
  });

  for (final (status, notice) in [
    ('error', 'The AI scene description was not available for this image.'),
    ('disabled', 'The AI scene description is turned off on the server.'),
  ]) {
    test('builds natural fallback without OCR dump when VLM is $status', () {
      final summary = summarize(
        withModule(successJson(), 'vlm', status: status),
      );
      expect(
        summary.description,
        'There is a bus in the center of the image. A person is also visible. '
        'A person appears relatively close on the left of the image.',
      );
      expect(summary.description, isNot(contains('Objects found')));
      expect(summary.description, isNot(contains('EMT')));
      expect(summary.readableText, 'EMT.');
      expect(summary.notices, [notice]);
    });
  }

  test('keeps object results when context fusion fails', () {
    final summary = summarize(withModule(successJson(), 'context_fusion'));
    expect(summary.objects.last.details, 'Relatively near, 62% confidence');
    expect(summary.notices.single, startsWith('Object position'));
  });

  test(
    'uses natural plurals and directs users to Read Text when only OCR exists',
    () {
      final json = withModule(successJson(), 'vlm');
      final analysis = json['analysis'] as Map<String, dynamic>;
      analysis['context'] = null;
      final objects = analysis['objects'] as List<dynamic>;
      objects.add(objects.last);

      expect(
        summarize(json).description,
        'There is a bus. 2 people are also visible. 2 people appear relatively close.',
      );

      analysis['objects'] = <dynamic>[];
      expect(
        summarize(json).description,
        'Readable text is visible in this image. Use Read Text to hear it.',
      );
      expect(summarize(json).readableText, 'EMT.');
    },
  );

  test('reports an empty scene only when every search succeeded', () {
    Map<String, dynamic> emptyScene() {
      final json = withModule(successJson(), 'vlm', status: 'disabled');
      final analysis = json['analysis'] as Map<String, dynamic>;
      analysis['objects'] = <dynamic>[];
      analysis['recognized_text'] = <dynamic>[];
      analysis['context'] = null;
      return json;
    }

    expect(summarize(emptyScene()).isEmpty, isTrue);
    expect(
      summarize(emptyScene()).description,
      'No objects or text were found in this image.',
    );

    final failed = summarize(withModule(emptyScene(), 'ocr'));
    expect(failed.isEmpty, isFalse);
    expect(
      failed.description,
      'There is not enough information to describe this image.',
    );
  });

  test('limits the description to a length Android speech accepts', () {
    final json = successJson();
    (json['analysis'] as Map<String, dynamic>)['scene_description'] =
        'a' * 5000;
    expect(summarize(json).description.length, lessThan(4000));
  });

  test('ignores blank associated text entries on fused objects', () {
    final json = successJson();
    final context =
        (json['analysis'] as Map<String, dynamic>)['context']
            as Map<String, dynamic>;
    final objects = context['objects'] as List<dynamic>;
    final firstObj = objects.first as Map<String, dynamic>;
    final associated = firstObj['associated_text'] as List<dynamic>;
    associated.add(<String, dynamic>{
      'text': '   ',
      'confidence': 0.5,
      'bounding_box': <String, dynamic>{'x1': 0, 'y1': 0, 'x2': 1, 'y2': 1},
      'association_method': 'overlap',
      'association_confidence': 0.5,
    });

    final summary = summarize(json);
    expect(
      summary.objects.first.details,
      'At middle depth, in the center of the image, 94% confidence, text: EMT',
    );
  });
}
