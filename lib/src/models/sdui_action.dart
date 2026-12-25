import 'package:equatable/equatable.dart';
import '../core/exceptions.dart';
import '../core/json_parser_utils.dart';
import '../core/validation_result.dart';

/// Defines the types of actions supported natively by the SDUI engine.
enum SduiActionType {
  navigate,
  apiCall,
  analyticsEvent,
  composite, // Used for arrays of actions
  unknown;

  static SduiActionType fromString(String? typeStr) {
    if (typeStr == null) return SduiActionType.unknown;
    switch (typeStr.toLowerCase()) {
      case 'navigate':
        return SduiActionType.navigate;
      case 'api_call':
        return SduiActionType.apiCall;
      case 'analytics_event':
        return SduiActionType.analyticsEvent;
      case 'composite':
        return SduiActionType.composite;
      default:
        return SduiActionType.unknown;
    }
  }
}

/// A structured declarative action intended to be delegated to the host app.
/// This prevents the SDUI package from coupling to GoRouter, Bloc, etc.
class SduiAction extends Equatable {
  final SduiActionType type;
  final String? route;
  final Map<String, dynamic>? params;
  final List<SduiAction>? actions; // For composite actions

  const SduiAction({required this.type, this.route, this.params, this.actions});

  /// Safely parses an action block, supporting composite arrays seamlessly.
  static SduiAction? fromJson(
    Map<String, dynamic>? json, {
    bool strictMode = false,
    ValidationResult? validationResult,
    String path = 'action',
    int depth = 0,
  }) {
    if (json == null) return null;

    if (depth > 32) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'action_depth_exceeded',
          path: path,
          expected: 'depth <= 32',
          actual: '${depth + 1}',
          recovery: strictMode ? 'fatal' : 'skipped_node',
        ),
      );
      if (strictMode) {
        throw JsonValidationException(
          'Composite action depth exceeded at $path',
          path: path,
          code: 'action_depth_exceeded',
          expected: 'depth <= 32',
          actual: '${depth + 1}',
        );
      }
      return null;
    }

    final typeStr = JsonParserUtils.safeString(
      json['type'],
      strict: strictMode,
      fieldName: 'type',
      path: '$path.type',
      validationResult: validationResult,
    );
    final type = SduiActionType.fromString(typeStr);

    if (type == SduiActionType.unknown) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'unknown_or_invalid_action',
          path: '$path.type',
          expected: 'navigate|api_call|analytics_event|composite',
          actual: typeStr ?? JsonParserUtils.kindOf(json['type']),
          recovery: strictMode ? 'fatal' : 'skipped_node',
        ),
      );
      if (strictMode) {
        throw JsonValidationException(
          'Unknown or invalid action type at $path.type',
          path: '$path.type',
          code: 'unknown_or_invalid_action',
          expected: 'navigate|api_call|analytics_event|composite',
          actual: typeStr ?? JsonParserUtils.kindOf(json['type']),
        );
      }
      return null;
    }

    if (type == SduiActionType.composite) {
      final rawActions = JsonParserUtils.asList(
        json['actions'],
        path: '$path.actions',
        code: 'invalid_composite_actions',
        strict: strictMode,
        validationResult: validationResult,
      );
      if (rawActions == null || rawActions.isEmpty) {
        if (strictMode) {
          throw JsonValidationException(
            'Composite action requires a non-empty actions array at $path.actions',
            path: '$path.actions',
            code: 'invalid_composite_actions',
            expected: 'non-empty array',
            actual: json.containsKey('actions')
                ? JsonParserUtils.kindOf(json['actions'])
                : 'missing',
          );
        }
        return null;
      }
      final parsedActions = <SduiAction>[];
      for (var i = 0; i < rawActions.length; i++) {
        final child = JsonParserUtils.asObject(
          rawActions[i],
          path: '$path.actions[$i]',
          code: 'invalid_action_item',
          strict: strictMode,
          validationResult: validationResult,
        );
        if (child == null) {
          if (strictMode) continue;
          return null;
        }
        final parsed = SduiAction.fromJson(
          child,
          strictMode: strictMode,
          validationResult: validationResult,
          path: '$path.actions[$i]',
          depth: depth + 1,
        );
        if (parsed == null) return null;
        parsedActions.add(parsed);
      }

      return SduiAction(type: type, actions: parsedActions);
    }

    final routeValue = json['route'];
    if (type == SduiActionType.navigate && routeValue is! String) {
      final issue = ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_action_route',
        path: '$path.route',
        expected: 'string',
        actual: JsonParserUtils.kindOf(routeValue),
        recovery: strictMode ? 'fatal' : 'skipped_node',
      );
      validationResult?.addIssue(issue);
      if (strictMode) {
        throw JsonValidationException(
          'Invalid navigation route at $path.route',
          path: '$path.route',
          code: 'invalid_action_route',
          expected: 'string',
          actual: JsonParserUtils.kindOf(routeValue),
        );
      }
      return null;
    }
    final paramsValue = json['params'];
    if (paramsValue != null && paramsValue is! Map) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'invalid_action_params',
          path: '$path.params',
          expected: 'object',
          actual: JsonParserUtils.kindOf(paramsValue),
          recovery: strictMode ? 'fatal' : 'skipped_node',
        ),
      );
      if (strictMode) {
        throw JsonValidationException(
          'Invalid action params at $path.params',
          path: '$path.params',
          code: 'invalid_action_params',
          expected: 'object',
          actual: JsonParserUtils.kindOf(paramsValue),
        );
      }
      return null;
    }

    return SduiAction(
      type: type,
      route: routeValue is String ? routeValue : null,
      params: paramsValue is Map
          ? Map<String, dynamic>.from(paramsValue)
          : null,
    );
  }

  @override
  List<Object?> get props => [type, route, params, actions];
}
