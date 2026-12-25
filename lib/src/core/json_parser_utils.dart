import 'exceptions.dart';
import 'validation_result.dart';

class JsonParserUtils {
  static String kindOf(dynamic value) {
    if (value == null) return 'null';
    if (value is bool) return 'boolean';
    if (value is int) return 'integer';
    if (value is double) return 'number';
    if (value is num) return 'number';
    if (value is String) return 'string';
    if (value is List) return 'array';
    if (value is Map) return 'object';
    return value.runtimeType.toString();
  }

  static Map<String, dynamic>? asObject(
    dynamic value, {
    required String path,
    required String code,
    bool strict = false,
    ValidationResult? validationResult,
  }) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    final issue = ValidationIssue(
      severity: ValidationSeverity.error,
      code: code,
      path: path,
      expected: 'object',
      actual: kindOf(value),
      recovery: 'skipped_node',
    );
    validationResult?.addIssue(issue);
    if (strict) {
      throw JsonValidationException(
        'Invalid value at $path: expected object',
        path: path,
        code: code,
        expected: 'object',
        actual: kindOf(value),
      );
    }
    return null;
  }

  static List<dynamic>? asList(
    dynamic value, {
    required String path,
    required String code,
    bool strict = false,
    ValidationResult? validationResult,
  }) {
    if (value == null) return null;
    if (value is List) return value;
    final issue = ValidationIssue(
      severity: ValidationSeverity.error,
      code: code,
      path: path,
      expected: 'array',
      actual: kindOf(value),
      recovery: 'empty_collection',
    );
    validationResult?.addIssue(issue);
    if (strict) {
      throw JsonValidationException(
        'Invalid value at $path: expected array',
        path: path,
        code: code,
        expected: 'array',
        actual: kindOf(value),
      );
    }
    return const [];
  }

  static double? finiteDouble(
    dynamic value, {
    required String path,
    bool strict = false,
    double? defaultValue,
    bool nonNegative = true,
    ValidationResult? validationResult,
  }) {
    final parsed = safeDouble(
      value,
      strict: false,
      fieldName: path,
      path: path,
      validationResult: validationResult,
    );
    if (parsed == null) return defaultValue;
    if (parsed.isFinite && (!nonNegative || parsed >= 0)) return parsed;
    validationResult?.addIssue(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_dimension',
        path: path,
        expected: nonNegative ? 'finite_nonnegative_number' : 'finite_number',
        actual: kindOf(value),
        recovery: strict ? 'fatal' : 'defaulted',
      ),
    );
    if (strict) {
      throw JsonValidationException(
        'Invalid dimension at $path',
        path: path,
        code: 'invalid_dimension',
        expected: nonNegative ? 'finite_nonnegative_number' : 'finite_number',
        actual: kindOf(value),
      );
    }
    return defaultValue;
  }

  static int? positiveInt(
    dynamic value, {
    required String path,
    bool strict = false,
    int defaultValue = 4,
    ValidationResult? validationResult,
  }) {
    final parsed = safeInt(
      value,
      strict: false,
      fieldName: path,
      path: path,
      validationResult: validationResult,
    );
    if (parsed != null && parsed > 0) return parsed;
    if (value != null) {
      validationResult?.addIssue(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'invalid_column_count',
          path: path,
          expected: 'positive_integer',
          actual: kindOf(value),
          recovery: strict ? 'fatal' : 'defaulted',
        ),
      );
    }
    if (strict && value != null) {
      throw JsonValidationException(
        'Invalid column count at $path',
        path: path,
        code: 'invalid_column_count',
        expected: 'positive_integer',
        actual: kindOf(value),
      );
    }
    return defaultValue;
  }

  /// Safely extracts and casts a string from a dynamic JSON value.
  /// If [strict] is true, throws a FormatException if the value is not exactly a String.
  static String? safeString(
    dynamic value, {
    bool strict = false,
    String fieldName = 'unknown',
    String path = '',
    ValidationResult? validationResult,
  }) {
    if (value == null) return null;
    if (value is String) return value;
    if (strict) {
      throw JsonValidationException(
        'Invalid value at ${path.isEmpty ? fieldName : path}: expected string',
        path: path.isEmpty ? fieldName : path,
        code: 'invalid_string',
        expected: 'string',
        actual: kindOf(value),
      );
    }
    validationResult?.addIssue(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_string',
        path: path.isEmpty ? fieldName : path,
        expected: 'string',
        actual: kindOf(value),
        recovery: 'defaulted',
      ),
    );
    return null;
  }

  /// Safely extracts a double.
  /// If [strict] is true, throws a FormatException if the value is not a num.
  static double? safeDouble(
    dynamic value, {
    bool strict = false,
    String fieldName = 'unknown',
    String path = '',
    ValidationResult? validationResult,
  }) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (strict) {
      throw JsonValidationException(
        'Invalid value at ${path.isEmpty ? fieldName : path}: expected number',
        path: path.isEmpty ? fieldName : path,
        code: 'invalid_number',
        expected: 'number',
        actual: kindOf(value),
      );
    }
    validationResult?.addIssue(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_number',
        path: path.isEmpty ? fieldName : path,
        expected: 'number',
        actual: kindOf(value),
        recovery: 'defaulted',
      ),
    );
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Safely extracts an integer.
  static int? safeInt(
    dynamic value, {
    bool strict = false,
    String fieldName = 'unknown',
    String path = '',
    ValidationResult? validationResult,
  }) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    if (strict) {
      throw JsonValidationException(
        'Invalid value at ${path.isEmpty ? fieldName : path}: expected integer',
        path: path.isEmpty ? fieldName : path,
        code: 'invalid_integer',
        expected: 'integer',
        actual: kindOf(value),
      );
    }
    validationResult?.addIssue(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_integer',
        path: path.isEmpty ? fieldName : path,
        expected: 'integer',
        actual: kindOf(value),
        recovery: 'defaulted',
      ),
    );
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Safely checks boolean state.
  static bool? safeBool(
    dynamic value, {
    bool strict = false,
    String fieldName = 'unknown',
    String path = '',
    ValidationResult? validationResult,
  }) {
    if (value == null) return null;
    if (value is bool) return value;
    if (strict) {
      throw JsonValidationException(
        'Invalid value at ${path.isEmpty ? fieldName : path}: expected boolean',
        path: path.isEmpty ? fieldName : path,
        code: 'invalid_boolean',
        expected: 'boolean',
        actual: kindOf(value),
      );
    }
    validationResult?.addIssue(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'invalid_boolean',
        path: path.isEmpty ? fieldName : path,
        expected: 'boolean',
        actual: kindOf(value),
        recovery: 'defaulted',
      ),
    );
    if (strict) {
      throw FormatException(
        'Strict validation failed: Expected bool for field "$fieldName", but got ${value.runtimeType}',
      );
    }
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    if (value is num) return value > 0;
    return null;
  }
}
