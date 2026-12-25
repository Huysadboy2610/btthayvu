import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Supported arithmetic operations in Smart Calculator.
/// Core operations (Task 2): add, subtract, multiply, divide.
/// Extension operations (Task 7): modulo, power.
enum MathOperation {
  add(
    key: 'add',
    symbol: '+',
    label: 'Addition',
    description: 'Adds two numbers together (A + B)',
    example: '10 + 5 = 15',
    icon: Icons.add,
    color: Color(0xFF1E88E5),
    referenceUrl: 'https://dart.dev/language/operators#arithmetic-operators',
    isExtension: false,
  ),
  subtract(
    key: 'subtract',
    symbol: '−',
    label: 'Subtraction',
    description: 'Subtracts the second number from the first (A − B)',
    example: '10 − 5 = 5',
    icon: Icons.remove,
    color: Color(0xFFFB8C00),
    referenceUrl: 'https://dart.dev/language/operators#arithmetic-operators',
    isExtension: false,
  ),
  multiply(
    key: 'multiply',
    symbol: '×',
    label: 'Multiplication',
    description: 'Multiplies two numbers together (A × B)',
    example: '10 × 5 = 50',
    icon: Icons.close,
    color: Color(0xFF00897B),
    referenceUrl: 'https://dart.dev/language/operators#arithmetic-operators',
    isExtension: false,
  ),
  divide(
    key: 'divide',
    symbol: '÷',
    label: 'Division',
    description: 'Divides the first number by a non-zero second number (A ÷ B)',
    example: '10 ÷ 4 = 2.5',
    icon: Icons.functions,
    color: Color(0xFFE53935),
    referenceUrl: 'https://dart.dev/language/operators#arithmetic-operators',
    isExtension: false,
  ),
  modulo(
    key: 'modulo',
    symbol: '%',
    label: 'Modulo',
    description: 'Finds the remainder of dividing A by non-zero B (A % B)',
    example: '10 % 3 = 1',
    icon: Icons.percent,
    color: Color(0xFF8E24AA),
    referenceUrl: 'https://dart.dev/language/operators#arithmetic-operators',
    isExtension: true,
  ),
  power(
    key: 'power',
    symbol: '^',
    label: 'Power',
    description: 'Raises A to the exponent B (A ^ B)',
    example: '2 ^ 8 = 256',
    icon: Icons.bolt,
    color: Color(0xFF5E35B1),
    referenceUrl: 'https://api.dart.dev/dart-math/pow.html',
    isExtension: true,
  );

  const MathOperation({
    required this.key,
    required this.symbol,
    required this.label,
    required this.description,
    required this.example,
    required this.icon,
    required this.color,
    required this.referenceUrl,
    required this.isExtension,
  });

  final String key;
  final String symbol;
  final String label;
  final String description;
  final String example;
  final IconData icon;
  final Color color;
  final String referenceUrl;
  final bool isExtension;

  static MathOperation fromKey(String key) {
    return MathOperation.values.firstWhere(
      (op) => op.key == key,
      orElse: () => MathOperation.add,
    );
  }
}

/// Formats numeric values ONLY for UI display while keeping raw doubles in data.
String formatNumber(double value) {
  if (!value.isFinite) {
    return 'Invalid';
  }
  final normalized = value == 0 ? 0.0 : value;
  if (normalized == normalized.truncateToDouble() &&
      normalized.abs() < 1e12) {
    return normalized.toInt().toString();
  }
  if (normalized.abs() >= 1e12 ||
      (normalized.abs() > 0 && normalized.abs() < 1e-6)) {
    return normalized.toStringAsExponential(4);
  }
  var formatted = normalized.toStringAsFixed(8);
  formatted = formatted.replaceFirst(RegExp(r'\.?0+$'), '');
  return formatted == '-0' ? '0' : formatted;
}

/// Formats a [DateTime] into a short HH:mm:ss string for list rows.
String formatTime(DateTime timestamp) {
  final h = timestamp.hour.toString().padLeft(2, '0');
  final m = timestamp.minute.toString().padLeft(2, '0');
  final s = timestamp.second.toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// Formats a [DateTime] into a full readable date and time for detail views.
String formatDateTime(DateTime timestamp) {
  final y = timestamp.year.toString().padLeft(4, '0');
  final mo = timestamp.month.toString().padLeft(2, '0');
  final d = timestamp.day.toString().padLeft(2, '0');
  return '$y-$mo-$d ${formatTime(timestamp)}';
}

/// Data model representing a single valid calculation (Section 6).
/// Stores numeric values as [double] and formats only for display.
class Calculation {
  const Calculation({
    required this.id,
    required this.numberA,
    required this.numberB,
    required this.operation,
    required this.result,
    required this.timestamp,
  });

  final String id;
  final double numberA;
  final double numberB;
  final MathOperation operation;
  final double result;
  final DateTime timestamp;

  String get formattedA => formatNumber(numberA);
  String get formattedB => formatNumber(numberB);
  String get formattedResult => formatNumber(result);
  String get expression => '$formattedA ${operation.symbol} $formattedB';
  String get fullEquation => '$expression = $formattedResult';
  String get formattedTime => formatTime(timestamp);
  String get formattedDateTime => formatDateTime(timestamp);

  Map<String, dynamic> toJson() => {
    'id': id,
    'numberA': numberA,
    'numberB': numberB,
    'operation': operation.key,
    'result': result,
    'timestamp': timestamp.toIso8601String(),
  };

  factory Calculation.fromJson(Map<String, dynamic> json) {
    return Calculation(
      id: json['id'] as String,
      numberA: (json['numberA'] as num).toDouble(),
      numberB: (json['numberB'] as num).toDouble(),
      operation: MathOperation.fromKey(json['operation'] as String),
      result: (json['result'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Result of validating and evaluating an arithmetic expression.
class CalculationOutcome {
  const CalculationOutcome.success(this.calculation) : errorMessage = null;
  const CalculationOutcome.error(this.errorMessage) : calculation = null;

  final Calculation? calculation;
  final String? errorMessage;

  bool get isSuccess => calculation != null;
}

/// Pure calculation and validation engine (Task 2).
class CalculatorEngine {
  static int _idCounter = 0;

  static String _nextId(DateTime now) {
    _idCounter += 1;
    return '${now.microsecondsSinceEpoch}_$_idCounter';
  }

  static CalculationOutcome evaluate({
    required String rawA,
    required String rawB,
    required MathOperation operation,
    DateTime? now,
  }) {
    final trimmedA = rawA.trim();
    final trimmedB = rawB.trim();

    if (trimmedA.isEmpty || trimmedB.isEmpty) {
      return const CalculationOutcome.error(
        'Please enter both Number A and Number B.',
      );
    }

    final a = double.tryParse(trimmedA);
    final b = double.tryParse(trimmedB);

    if (a == null || b == null) {
      return const CalculationOutcome.error(
        'Invalid input. Please enter valid numbers (decimals and negatives supported).',
      );
    }

    if (!a.isFinite || !b.isFinite) {
      return const CalculationOutcome.error(
        'Inputs must be finite numbers.',
      );
    }

    if (operation == MathOperation.divide && b == 0) {
      return const CalculationOutcome.error('Cannot divide by zero.');
    }

    if (operation == MathOperation.modulo && b == 0) {
      return const CalculationOutcome.error('Cannot compute modulo by zero.');
    }

    final double rawResult;
    switch (operation) {
      case MathOperation.add:
        rawResult = a + b;
      case MathOperation.subtract:
        rawResult = a - b;
      case MathOperation.multiply:
        rawResult = a * b;
      case MathOperation.divide:
        rawResult = a / b;
      case MathOperation.modulo:
        rawResult = a % b;
      case MathOperation.power:
        rawResult = math.pow(a, b).toDouble();
    }

    if (!rawResult.isFinite) {
      return const CalculationOutcome.error(
        'Calculation result is not finite (overflow or undefined).',
      );
    }

    final normalizedResult = rawResult == 0 ? 0.0 : rawResult;
    final timestamp = now ?? DateTime.now();

    return CalculationOutcome.success(
      Calculation(
        id: _nextId(timestamp),
        numberA: a == 0 ? 0.0 : a,
        numberB: b == 0 ? 0.0 : b,
        operation: operation,
        result: normalizedResult,
        timestamp: timestamp,
      ),
    );
  }
}
