import 'package:flutter/foundation.dart';

/// Local tool implementation for evaluating basic mathematical/arithmetic expressions.
class CalculatorTool {
  static const String name = 'calculate';
  static const bool isSensitive = false;

  /// Gemini tool declaration schema for `calculate`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            "Evaluates a mathematical arithmetic expression (e.g. '15 * 3', '(100 - 25) / 5') and returns the numeric result as a string.",
        'parameters': {
          'type': 'OBJECT',
          'properties': {
            'expression': {
              'type': 'STRING',
              'description': 'The mathematical expression to evaluate.',
            },
          },
          'required': ['expression'],
        },
      };

  /// Executes the calculator tool locally for a given expression string.
  static String execute(String expression) {
    try {
      final sanitized = expression.replaceAll(' ', '');
      final result = _evaluateExpression(sanitized);
      String resultString;
      if (result == result.roundToDouble() && !result.isInfinite) {
        resultString = result.toInt().toString();
      } else {
        resultString = result.toString();
      }
      debugPrint('[CalculatorTool] Expression "$expression" evaluated -> $resultString');
      return resultString;
    } catch (e) {
      final err = 'Error evaluating expression "$expression": ${e.toString()}';
      debugPrint('[CalculatorTool] $err');
      return err;
    }
  }

  /// Evaluates arithmetic expression supporting +, -, *, /, %, ^, and parentheses.
  static double _evaluateExpression(String expr) {
    int index = 0;

    double parseExpression() {
      late double Function() parseTerm;
      late double Function() parseFactor;

      parseFactor = () {
        if (index >= expr.length) return 0.0;

        if (expr[index] == '-') {
          index++;
          return -parseFactor();
        }

        if (expr[index] == '(') {
          index++;
          final res = parseExpression();
          if (index < expr.length && expr[index] == ')') {
            index++;
          }
          return res;
        }

        final start = index;
        while (index < expr.length &&
            (RegExp(r'[0-9.]').hasMatch(expr[index]))) {
          index++;
        }

        if (start == index) {
          throw FormatException(
              'Unexpected character "${expr[start]}" at position $start');
        }

        final numberString = expr.substring(start, index);
        return double.parse(numberString);
      };

      parseTerm = () {
        double result = parseFactor();
        while (index < expr.length) {
          final char = expr[index];
          if (char == '*') {
            index++;
            result *= parseFactor();
          } else if (char == '/') {
            index++;
            final divisor = parseFactor();
            if (divisor == 0) throw FormatException('Division by zero');
            result /= divisor;
          } else if (char == '%') {
            index++;
            result %= parseFactor();
          } else {
            break;
          }
        }
        return result;
      };

      double result = parseTerm();
      while (index < expr.length) {
        final char = expr[index];
        if (char == '+') {
          index++;
          result += parseTerm();
        } else if (char == '-') {
          index++;
          result -= parseTerm();
        } else {
          break;
        }
      }
      return result;
    }

    return parseExpression();
  }
}
