import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/mini_apps/data/samples/sample_apps.dart';
import 'package:app/features/mini_apps/domain/services/spec_validator.dart';

void main() {
  const validator = SpecValidator();

  Map<String, dynamic> scaffold(Map<String, dynamic> body) => {
        'type': 'scaffold',
        'body': body,
      };

  test('accepts the sample To-Do screen', () {
    final screen = sampleTodoApp['screen'] as Map<String, dynamic>;
    final report = validator.validate(
      screen,
      collections: {'tasks'},
      stateKeys: {'openCount', 'doneCount'},
    );
    expect(report.errors, isEmpty);
    expect(report.warnings, isEmpty);
  });

  test('needs a scaffold at the root', () {
    final report = validator.validate(
      {'type': 'column', 'children': <Object>[]},
      collections: const {},
    );
    expect(report.errors.single, contains('scaffold'));
  });

  test('removes a root appBar with a warning', () {
    final report = validator.validate(
      {
        'type': 'scaffold',
        'appBar': {'type': 'appBar'},
        'body': {'type': 'text', 'data': 'Hi'},
      },
      collections: const {},
    );
    expect(report.isValid, isTrue);
    expect(report.screen.containsKey('appBar'), isFalse);
    expect(report.warnings, hasLength(1));
  });

  test('blocks network actions and widgets', () {
    final report = validator.validate(
      scaffold({
        'type': 'column',
        'children': [
          {'type': 'networkWidget'},
          {
            'type': 'filledButton',
            'child': {'type': 'text', 'data': 'Send'},
            'onPressed': {'actionType': 'networkRequest', 'url': 'x'},
          },
        ],
      }),
      collections: const {},
    );
    expect(report.errors, hasLength(2));
  });

  test('rejects unknown widgets only in widget slots', () {
    final report = validator.validate(
      scaffold({
        'type': 'container',
        'decoration': {
          'gradient': {'type': 'linear'},
        },
        'child': {'type': 'fancyWidget'},
      }),
      collections: const {},
    );
    expect(report.errors.single, contains('fancyWidget'));
  });

  test('checks Canvas actions', () {
    final report = validator.validate(
      scaffold({
        'type': 'column',
        'children': [
          {
            'type': 'textButton',
            'onPressed': {
              'actionType': 'canvasInsert',
              'collection': 'unknown',
              'values': {'a': 1},
            },
          },
          {
            'type': 'textButton',
            'onPressed': {'actionType': 'canvasDelete', 'collection': 'tasks'},
          },
        ],
      }),
      collections: {'tasks'},
    );
    expect(report.errors, hasLength(2));
    expect(report.errors.first, contains('unknown'));
    expect(report.errors.last, contains('"id"'));
  });

  test('stops updateList on a collection key', () {
    final report = validator.validate(
      scaffold({
        'type': 'textButton',
        'onPressed': {
          'actionType': 'updateList',
          'key': 'tasks',
          'op': 'clear',
        },
      }),
      collections: {'tasks'},
    );
    expect(report.errors.single, contains('canvasDelete'));
  });

  test('warns about a list bound to an unknown key', () {
    final report = validator.validate(
      scaffold({
        'type': 'listView',
        'items': '{{todos}}',
        'itemTemplate': {'type': 'text', 'data': '{{title}}'},
      }),
      collections: {'tasks'},
    );
    expect(report.isValid, isTrue);
    expect(report.warnings.single, contains('todos'));
  });
}
