// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sdui_engine/sdui_engine.dart';

class StubStringConfig extends ItemConfig {
  final String text;

  const StubStringConfig({required this.text, super.id});

  @override
  Widget build(BuildContext context) => Text(text);

  @override
  List<Object?> get props => super.props..add(text);
}

void main() {
  group('SduiConfig JSON Parsing Tests', () {
    late ComponentRegistry registry;

    setUp(() {
      registry = ComponentRegistry(
        fallbackBuilder: (type, json) =>
            StubStringConfig(text: 'Fallback: $type'),
      );
      registry.register(
        'string_item',
        (json) => StubStringConfig(text: json['text'] as String),
      );
    });

    test('Parses a complete valid configuration', () {
      final jsonPayload = {
        'version': 1,
        'sections': [
          {
            'type': 'header',
            'id': 'header_section',
            'title': 'My Header',
            'subtitle': 'Sub',
          },
          {
            'type': 'content_list',
            'id': 'list_section',
            'title': 'My List',
            'layoutType': 'horizontal',
            'hasMore': true,
            'nextPageUrl': '/api/v2',
            'items': [
              {'type': 'string_item', 'text': 'Item A'},
              {'type': 'unknown_magic', 'info': 'lost'},
            ],
          },
        ],
      };

      final parsed = SduiConfig.fromJson(
        jsonPayload,
        componentRegistry: registry,
      );

      expect(parsed.sections.length, 2);

      final header = parsed.sections[0] as HeaderSectionConfig;
      expect(header.id, 'header_section');
      expect(header.title, 'My Header');
      expect(header.subtitle, 'Sub');

      final list = parsed.sections[1] as ContentListSectionConfig;
      expect(list.id, 'list_section');
      expect(list.layoutType, ListLayoutType.horizontal);
      expect(list.hasMore, true);
      expect(list.nextPageUrl, '/api/v2');
      expect(list.items.length, 2);

      // Verify explicit parse mapped to the core builder
      final firstItem = list.items[0] as StubStringConfig;
      expect(firstItem.text, 'Item A');

      // Verify the fallback handled the unknown type correctly
      final fallbackItem = list.items[1] as StubStringConfig;
      expect(fallbackItem.text, 'Fallback: unknown_magic');
    });

    test('Throws JsonValidationException on unsupported version', () {
      final jsonPayload = {
        'version': 999, // Unsupported
        'sections': [],
      };

      expect(
        () => SduiConfig.fromJson(jsonPayload, componentRegistry: registry),
        throwsA(isA<JsonValidationException>()),
      );
    });

    test('Throws UnknownSectionException for unregistered section wrapper', () {
      final jsonPayload = {
        'version': 1,
        'sections': [
          {'type': 'not_a_real_section'},
        ],
      };

      expect(
        () => SduiConfig.fromJson(
          jsonPayload,
          componentRegistry: registry,
          strictMode: true,
        ),
        throwsA(isA<UnknownSectionException>()),
      );
    });

    test('Throws UnknownComponentException if no fallback provided', () {
      final strictRegistry = ComponentRegistry(); // no fallback

      final jsonPayload = {
        'version': 1,
        'sections': [
          {
            'type': 'action_grid',
            'actions': [
              {'type': 'ghost_button'},
            ],
          },
        ],
      };

      expect(
        () => SduiConfig.fromJson(
          jsonPayload,
          componentRegistry: strictRegistry,
          strictMode: true,
        ),
        throwsA(isA<UnknownComponentException>()),
      );
    });

    test('Validates empty and partial states do not crash', () {
      final jsonPayload = {
        'version': 1,
        'sections': [
          {'type': 'divider'}, // Missing all optional attributes
          {'type': 'banner'}, // Missing banners array
        ],
      };

      final parsed = SduiConfig.fromJson(
        jsonPayload,
        componentRegistry: registry,
      );
      expect(parsed.sections.length, 2);

      final divider = parsed.sections[0] as DividerSectionConfig;
      expect(divider.height, 32.0); // Default applied

      final banner = parsed.sections[1] as BannerSectionConfig;
      expect(banner.banners, isEmpty);
    });
    test(
      'Parses fromJsonAsync safely isolating load traces without locking UI',
      () async {
        final jsonPayload = {'version': 1, 'sections': []};

        final parsed = await SduiConfig.fromJsonAsync(
          jsonPayload,
          componentRegistry: registry,
        );
        expect(parsed.sections, isEmpty);
      },
    );

    test('Lenient mixed fixture skips invalid nodes and keeps siblings', () {
      final validation = ValidationResult();
      final parsed = SduiConfig.fromJson(
        {
          'version': 1,
          'sections': [
            {'type': 'header', 'id': 'welcome', 'title': 'Welcome'},
            42,
            {
              'type': 'content_list',
              'id': 'offers',
              'items': [
                {'type': 'string_item', 'text': 'Offer A'},
                null,
                {'type': 'string_item', 'text': 'Offer B'},
              ],
            },
            {'type': 'divider', 'id': 'footer'},
          ],
        },
        componentRegistry: registry,
        validationResult: validation,
      );

      expect(parsed.sections.length, 3);
      expect((parsed.sections[1] as ContentListSectionConfig).items.length, 2);
      expect(
        validation.issues.map((issue) => issue.path).toSet(),
        containsAll(['sections[1]', 'sections[2].items[1]']),
      );
    });

    test('Strict mixed fixture rejects the first malformed section', () {
      expect(
        () => SduiConfig.fromJson(
          {
            'version': 1,
            'sections': [
              {'type': 'header', 'title': 'Welcome'},
              42,
            ],
          },
          componentRegistry: registry,
          strictMode: true,
        ),
        throwsA(
          isA<JsonValidationException>().having(
            (error) => error.path,
            'path',
            'sections[1]',
          ),
        ),
      );
    });

    test(
      'Invalid grid dimensions are strict-rejected or lenient-defaulted',
      () {
        final strict = {
          'version': 1,
          'sections': [
            {'type': 'action_grid', 'crossAxisCount': 0, 'spacing': -2},
          ],
        };
        expect(
          () => SduiConfig.fromJson(
            strict,
            componentRegistry: registry,
            strictMode: true,
          ),
          throwsA(isA<JsonValidationException>()),
        );

        final parsed = SduiConfig.fromJson(strict, componentRegistry: registry);
        final grid = parsed.sections.single as ActionGridSectionConfig;
        expect(grid.crossAxisCount, 4);
        expect(grid.spacing, 16.0);
      },
    );
  });
}
