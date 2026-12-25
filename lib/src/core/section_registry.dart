import '../models/sdui_section_config.dart';
import 'component_registry.dart';
import 'exceptions.dart';
import 'json_parser_utils.dart';
import 'sdui_logger.dart';
import 'validation_result.dart';

typedef SectionBuilder =
    SduiSectionConfig Function(
      Map<String, dynamic> json,
      ComponentRegistry? registry, {
      bool strictMode,
      ValidationResult? validationResult,
    });

/// Package-private registry managing the parsing of layout sections.
class SectionRegistry {
  static final Map<String, SectionBuilder> _builders = {
    'header': (json, _, {strictMode = false, validationResult}) =>
        HeaderSectionConfig.fromJson(
          json,
          strictMode: strictMode,
          validationResult: validationResult,
        ),
    'banner': (json, registry, {strictMode = false, validationResult}) =>
        BannerSectionConfig.fromJson(
          json,
          registry: registry,
          strictMode: strictMode,
          validationResult: validationResult,
        ),
    'action_grid': (json, registry, {strictMode = false, validationResult}) =>
        ActionGridSectionConfig.fromJson(
          json,
          registry: registry,
          strictMode: strictMode,
          validationResult: validationResult,
        ),
    'content_list': (json, registry, {strictMode = false, validationResult}) =>
        ContentListSectionConfig.fromJson(
          json,
          registry: registry,
          strictMode: strictMode,
          validationResult: validationResult,
        ),
    'divider': (json, _, {strictMode = false, validationResult}) =>
        DividerSectionConfig.fromJson(
          json,
          strictMode: strictMode,
          validationResult: validationResult,
        ),
  };

  /// Validates existence of a base structural layout parser.
  static bool hasSection(String type) => _builders.containsKey(type);

  /// Builds a section given raw JSON.
  static SduiSectionConfig? buildSection(
    Map<String, dynamic> json,
    ComponentRegistry? registry, {
    Map<String, SectionBuilder>? customSectionBuilders,
    bool strictMode = false,
    ValidationResult? validationResult,
    String path = 'sections',
  }) {
    final type = JsonParserUtils.safeString(
      json['type'],
      strict: false,
      fieldName: 'type',
      path: '$path.type',
      validationResult: validationResult,
    );

    if (type == null) {
      SduiLogger.error(
        'Section JSON is structurally invalid (missing "type" string).',
      );
      if (strictMode) {
        throw JsonValidationException(
          'Section JSON missing "type" key.',
          path: '$path.type',
          code: 'invalid_section_type',
          expected: 'string',
          actual: json.containsKey('type')
              ? JsonParserUtils.kindOf(json['type'])
              : 'missing',
        );
      }
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'invalid_section_type',
          path: '$path.type',
          expected: 'string',
          actual: json.containsKey('type')
              ? JsonParserUtils.kindOf(json['type'])
              : 'missing',
          recovery: 'skipped_node',
        ),
      );
      return null;
    }

    if (type == 'custom') {
      SduiLogger.warn(
        'Encountered "custom" literal type which is deprecated. Use explicit custom types mapped via customSectionBuilders.',
      );
    }

    if (customSectionBuilders != null &&
        customSectionBuilders.containsKey(type)) {
      SduiLogger.info('Parsing custom application section layout > $type');
      return customSectionBuilders[type]!(
        json,
        registry,
        strictMode: strictMode,
        validationResult: validationResult,
        // Custom builders use their own existing signature.
      );
    }

    if (_builders.containsKey(type)) {
      SduiLogger.info('Parsing mapped internal section layout > $type');
      return _builders[type]!(
        json,
        registry,
        strictMode: strictMode,
        validationResult: validationResult,
      );
    } else {
      SduiLogger.error('Encountered unknown structural section type: $type');
      validationResult?.addError(
        'Encountered unknown structural section type: $type',
      );
      if (strictMode) throw UnknownSectionException(type);

      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.warning,
          code: 'unknown_section_type',
          path: '$path.type',
          expected: 'registered_section_type',
          actual: type,
          recovery: 'skipped_node',
        ),
      );
      return null;
    }
  }
}
