class ValidationResult {
  final List<String> errors = [];
  final List<String> warnings = [];
  final List<ValidationIssue> issues = [];

  bool get hasErrors => errors.isNotEmpty;
  bool get hasWarnings => warnings.isNotEmpty;

  void addError(String error) {
    errors.add(error);
    issues.add(
      ValidationIssue(
        severity: ValidationSeverity.error,
        code: 'validation_error',
        message: error,
      ),
    );
  }

  void addWarning(String warning) {
    warnings.add(warning);
    issues.add(
      ValidationIssue(
        severity: ValidationSeverity.warning,
        code: 'validation_warning',
        message: warning,
      ),
    );
  }

  void addIssue(ValidationIssue issue) {
    issues.add(issue);
    if (issue.severity == ValidationSeverity.error) {
      errors.add(issue.message);
    } else {
      warnings.add(issue.message);
    }
  }

  @override
  String toString() {
    return 'ValidationResult(errors: ${errors.length}, warnings: ${warnings.length})';
  }
}

enum ValidationSeverity { error, warning }

class ValidationIssue {
  final ValidationSeverity severity;
  final String code;
  final String? path;
  final String? expected;
  final String? actual;
  final String? recovery;
  final String message;

  const ValidationIssue({
    required this.severity,
    required this.code,
    this.path,
    this.expected,
    this.actual,
    this.recovery,
    this.message = '',
  });

  Map<String, dynamic> toJson() => {
    'severity': severity.name,
    'code': code,
    if (path != null) 'path': path,
    if (expected != null) 'expected': expected,
    if (actual != null) 'actual': actual,
    if (recovery != null) 'recovery': recovery,
  };
}
