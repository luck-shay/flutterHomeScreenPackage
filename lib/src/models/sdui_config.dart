import 'package:flutter/widgets.dart';
import '../core/component_registry.dart';
import '../core/section_registry.dart';
import '../core/exceptions.dart';
import '../core/json_parser_utils.dart';
import '../core/sdui_logger.dart';
import '../core/validation_result.dart';
import 'sdui_section_config.dart';

/// The root configuration object passed to the SduiScreen.
class SduiConfig {
  /// Expected JSON structure version to validate against backend breaking changes.
  static const int currentSupportedVersion = 1;

  /// The list of section configurations that define the layout.
  final List<SduiSectionConfig> sections;

  /// An optional app bar to use at the top of the scroll view.
  final Widget? appBar;

  /// Background color value of the home screen.
  final int? backgroundColorValue;

  /// Global fallback for when a component or section fails to render.
  final Widget Function(BuildContext context, Object error)? errorWidgetBuilder;

  /// Helper getter for rendering the translated color.
  Color? get backgroundColor =>
      backgroundColorValue != null ? Color(backgroundColorValue!) : null;

  const SduiConfig({
    required this.sections,
    this.appBar,
    this.backgroundColorValue,
    this.errorWidgetBuilder,
  });

  /// Asynchronously decodes a server-driven JSON layout into a fully instantiated [SduiConfig].
  /// This yields the main thread allowing smooth 60fps animations while parsing massive payload structures.
  /// We use microtask yielding because registry closures cannot cross distinct Isolate bounds.
  static Future<SduiConfig> fromJsonAsync(
    Map<String, dynamic> json, {
    ComponentRegistry? componentRegistry,
    Map<String, SectionBuilder>? customSectionBuilders,
    Widget Function(BuildContext context, Object error)? errorWidgetBuilder,
    bool debugMode = false,
    bool strictMode = false,
    ValidationResult? validationResult,
  }) async {
    // Yield the event loop to prevent freezing the main UI thread during massive JSON resolutions.
    await Future.delayed(Duration.zero);
    return SduiConfig.fromJson(
      json,
      componentRegistry: componentRegistry,
      customSectionBuilders: customSectionBuilders,
      errorWidgetBuilder: errorWidgetBuilder,
      debugMode: debugMode,
      strictMode: strictMode,
      validationResult: validationResult,
    );
  }

  /// Decodes a server-driven JSON layout into a fully instantiated [SduiConfig].
  ///
  /// The [componentRegistry] is strictly required if any inner layout components
  /// (lists, banners, grids) are present in the JSON payload to resolve their explicit items.
  factory SduiConfig.fromJson(
    Map<String, dynamic> json, {
    ComponentRegistry? componentRegistry,
    Map<String, SectionBuilder>? customSectionBuilders,
    Widget Function(BuildContext context, Object error)? errorWidgetBuilder,
    bool debugMode = false,
    bool strictMode = false,
    ValidationResult? validationResult,
  }) {
    SduiLogger.enableLogging = debugMode;
    SduiLogger.info('Initializing SDUI Engine parsing...');

    final root = json;
    if (!json.containsKey('version')) {
      final issue = JsonValidationException(
        'Missing root field: version',
        path: 'version',
        code: 'missing_version',
        expected: 'integer',
        actual: 'missing',
      );
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_version',
          path: 'version',
          expected: 'integer',
          actual: 'missing',
          recovery: 'fatal',
        ),
      );
      throw issue;
    }
    final version = JsonParserUtils.safeInt(
      root['version'],
      strict: true,
      fieldName: 'version',
      path: 'version',
      validationResult: validationResult,
    );
    if (version != currentSupportedVersion) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'unsupported_version',
          path: 'version',
          expected: '1',
          actual: version == null ? 'null' : '$version',
          recovery: 'fatal',
        ),
      );
      SduiLogger.error(
        'Unsupported JSON config version. Expected $currentSupportedVersion, but got $version.',
      );
      throw JsonValidationException(
        'Unsupported JSON config version. Expected $currentSupportedVersion, but got $version.',
        path: 'version',
        code: 'unsupported_version',
        expected: '1',
        actual: version == null ? 'null' : '$version',
      );
    }

    SduiLogger.info('Engine version validated correctly: $version');

    if (!json.containsKey('sections')) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_sections',
          path: 'sections',
          expected: 'array',
          actual: 'missing',
          recovery: strictMode ? 'fatal' : 'empty_layout',
        ),
      );
      if (strictMode) {
        throw JsonValidationException(
          'Missing root field: sections',
          path: 'sections',
          code: 'missing_sections',
          expected: 'array',
          actual: 'missing',
        );
      }
      return SduiConfig(
        sections: const [],
        errorWidgetBuilder: errorWidgetBuilder,
      );
    }

    final rawSections =
        JsonParserUtils.asList(
          json['sections'],
          path: 'sections',
          code: 'invalid_sections',
          strict: strictMode,
          validationResult: validationResult,
        ) ??
        const [];
    final List<SduiSectionConfig> parsedSections = [];

    for (var i = 0; i < rawSections.length; i++) {
      final path = 'sections[$i]';
      final sectionMap = JsonParserUtils.asObject(
        rawSections[i],
        path: path,
        code: 'invalid_section',
        strict: strictMode,
        validationResult: validationResult,
      );
      if (sectionMap == null) continue;
      sectionMap['_sdui_path'] = path;
      try {
        final section = SectionRegistry.buildSection(
          sectionMap,
          componentRegistry,
          customSectionBuilders: customSectionBuilders,
          strictMode: strictMode,
          validationResult: validationResult,
          path: path,
        );
        if (section != null) parsedSections.add(section);
      } on UnknownSectionException {
        rethrow;
      } on UnknownComponentException {
        rethrow;
      } on JsonValidationException {
        rethrow;
      } catch (_) {
        rethrow;
      }
    }

    SduiLogger.info('Successfully parsed ${parsedSections.length} sections.');

    return SduiConfig(
      sections: parsedSections,
      backgroundColorValue: JsonParserUtils.safeInt(
        json['backgroundColorValue'],
        strict: strictMode,
      ),
      appBar:
          null, // AppBar is untyped flutter widget, omitted from typical pure JSON representations.
      errorWidgetBuilder: errorWidgetBuilder,
    );
  }
}
