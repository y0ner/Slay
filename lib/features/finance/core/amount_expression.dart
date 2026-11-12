import '../domain/money.dart';

/// Evalúa la expresión que el usuario escribe en el teclado financiero.
///
/// Soporta suma, resta, multiplicación y división con precedencia normal.
/// El teclado principal solo ofrece `-`, pero la calculadora integrada
/// agrega `+`, `×` y `÷`. Se aceptan los símbolos visibles o sus
/// equivalentes ASCII.
///
/// Devuelve `null` si la expresión está vacía, incompleta o es inválida.
double? evaluateFinanceExpression(String input) {
  final normalized = input
      .replaceAll(',', '')
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-')
      .trim();
  if (normalized.isEmpty) return null;

  final parser = _ExpressionParser(normalized);
  final value = parser.parseExpression();
  parser.skipWhitespace();
  if (value == null || !parser.atEnd || !value.isFinite) return null;
  return roundMoney(value);
}

/// Agrupa los miles de un número mientras se escribe, conservando el
/// punto decimal y los ceros que el usuario todavía está tecleando.
///
/// Si [raw] es una expresión (`20000-15000`) se devuelve tal cual: el
/// usuario ve los operadores y los evalúa con Finalizar o la calculadora.
String formatFinanceInput(String raw) {
  final match = RegExp(r'^(-?)(\d+)(\.\d*)?$').firstMatch(raw);
  if (match == null) return raw;

  final integer = match.group(2)!;
  final grouped = integer.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${match.group(1)!}$grouped${match.group(3) ?? ''}';
}

class _ExpressionParser {
  _ExpressionParser(this.source);

  final String source;
  int index = 0;

  bool get atEnd => index >= source.length;

  void skipWhitespace() {
    while (!atEnd && source[index].trim().isEmpty) {
      index++;
    }
  }

  double? parseExpression() {
    final first = parseTerm();
    if (first == null) return null;
    var value = first;

    while (true) {
      skipWhitespace();
      if (atEnd) return value;
      final operator = source[index];
      if (operator != '+' && operator != '-') return value;
      index++;
      final right = parseTerm();
      if (right == null) return null;
      value = operator == '+' ? value + right : value - right;
    }
  }

  double? parseTerm() {
    final first = parseFactor();
    if (first == null) return null;
    var value = first;

    while (true) {
      skipWhitespace();
      if (atEnd) return value;
      final operator = source[index];
      if (operator != '*' && operator != '/') return value;
      index++;
      final right = parseFactor();
      if (right == null) return null;
      if (operator == '/' && right == 0) return null;
      value = operator == '*' ? value * right : value / right;
    }
  }

  double? parseFactor() {
    skipWhitespace();
    if (atEnd) return null;

    if (source[index] == '+' || source[index] == '-') {
      final sign = source[index++];
      final value = parseFactor();
      if (value == null) return null;
      return sign == '-' ? -value : value;
    }
    return parseNumber();
  }

  double? parseNumber() {
    skipWhitespace();
    final start = index;
    var hasDot = false;

    while (!atEnd) {
      final char = source[index];
      final isDigit = char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;
      if (isDigit) {
        index++;
        continue;
      }
      if (char == '.') {
        if (hasDot) break;
        hasDot = true;
        index++;
        continue;
      }
      break;
    }

    if (index == start) return null;
    return double.tryParse(source.substring(start, index));
  }
}
