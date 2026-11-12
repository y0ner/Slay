import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/amount_expression.dart';
import '../../core/finance_formatters.dart';
import '../../theme/finance_theme.dart';
import '../../../../core/theme/terminal_theme.dart';

/// Teclado numérico propio del formulario de Finanzas.
///
/// Reemplaza al teclado del sistema para el importe y la comisión. La
/// rejilla 4x4 conserva la disposición de los screenshots; la tecla de
/// calculadora abre una hoja con operaciones aritméticas completas.
/// Soporta entrada táctil y teclado físico (PC/Linux) mediante [HardwareKeyboard].
class CustomNumericKeypad extends StatefulWidget {
  const CustomNumericKeypad({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onDone,
    required this.onClose,
    required this.accentColor,
    this.targetLabel = 'Importe',
  });

  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onDone;
  final VoidCallback onClose;
  final Color accentColor;
  final String targetLabel;

  @override
  State<CustomNumericKeypad> createState() => _CustomNumericKeypadState();
}

class _CustomNumericKeypadState extends State<CustomNumericKeypad> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'CustomNumericKeypad');
  bool _calculatorOpen = false;

  static const int _maxLength = 24;

  Color get _accentForeground => widget.accentColor.computeLuminance() > 0.6
      ? FinanceColors.background
      : Colors.white;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _focusNode.dispose();
    super.dispose();
  }

  bool _onHardwareKey(KeyEvent event) {
    if (!mounted || _calculatorOpen) return false;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary.context?.widget is EditableText) {
      return false;
    }
    return _handleKeyEvent(event);
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return false;
    }

    final key = event.logicalKey;

    // 1. Dígitos 0..9
    String? digit;
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      digit = '0';
    } else if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      digit = '1';
    } else if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      digit = '2';
    } else if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      digit = '3';
    } else if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      digit = '4';
    } else if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      digit = '5';
    } else if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      digit = '6';
    } else if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      digit = '7';
    } else if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      digit = '8';
    } else if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
      digit = '9';
    } else if (event.character != null && RegExp(r'^[0-9]$').hasMatch(event.character!)) {
      digit = event.character;
    }

    if (digit != null) {
      _digit(digit);
      return true;
    }

    // 2. Punto o coma decimal
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.comma ||
        key == LogicalKeyboardKey.numpadDecimal ||
        event.character == '.' ||
        event.character == ',') {
      _decimal();
      return true;
    }

    // 3. Borrado (Backspace / Delete)
    if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      _backspace();
      return true;
    }

    // 4. Operadores aritméticos
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract ||
        event.character == '-') {
      _minus();
      return true;
    }
    if (key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd ||
        event.character == '+') {
      if (widget.value.isNotEmpty && !'+-*/'.contains(widget.value[widget.value.length - 1])) {
        _append('+');
      }
      return true;
    }
    if (key == LogicalKeyboardKey.asterisk ||
        key == LogicalKeyboardKey.numpadMultiply ||
        event.character == '*') {
      if (widget.value.isNotEmpty && !'+-*/'.contains(widget.value[widget.value.length - 1])) {
        _append('*');
      }
      return true;
    }
    if (key == LogicalKeyboardKey.slash ||
        key == LogicalKeyboardKey.numpadDivide ||
        event.character == '/') {
      if (widget.value.isNotEmpty && !'+-*/'.contains(widget.value[widget.value.length - 1])) {
        _append('/');
      }
      return true;
    }

    // 5. Igual (=) para evaluar expresión
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadEqual ||
        event.character == '=') {
      final val = evaluateFinanceExpression(widget.value);
      if (val != null) {
        final formatted = val == val.roundToDouble()
            ? val.toStringAsFixed(0)
            : val.toStringAsFixed(2);
        widget.onChanged(formatted);
      }
      return true;
    }

    // 6. Enter / Finalizar
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      widget.onDone();
      return true;
    }

    // 7. Escape / Cerrar
    if (key == LogicalKeyboardKey.escape) {
      widget.onClose();
      return true;
    }

    return false;
  }

  void _append(String token) {
    if (widget.value.length >= _maxLength) return;
    widget.onChanged('${widget.value}$token');
  }

  void _digit(String digit) {
    if (widget.value == '0') {
      widget.onChanged(digit);
      return;
    }
    _append(digit);
  }

  void _decimal() {
    if (widget.value.length >= _maxLength) return;
    final lastOperator = widget.value.lastIndexOf(RegExp(r'[+\-*/]'));
    final current = lastOperator == -1
        ? widget.value
        : widget.value.substring(lastOperator + 1);
    if (current.contains('.')) return;
    widget.onChanged(current.isEmpty ? '${widget.value}0.' : '${widget.value}.');
  }

  void _minus() {
    if (widget.value.length >= _maxLength) return;
    if (widget.value.isEmpty) {
      widget.onChanged('-');
      return;
    }
    if ('+-*/'.contains(widget.value[widget.value.length - 1])) return;
    widget.onChanged('${widget.value}-');
  }

  void _backspace() {
    if (widget.value.isEmpty) return;
    widget.onChanged(widget.value.substring(0, widget.value.length - 1));
  }

  Future<void> _openCalculator(BuildContext context) async {
    setState(() => _calculatorOpen = true);
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _CalculatorSheet(initial: widget.value, accentColor: widget.accentColor),
    );
    if (mounted) setState(() => _calculatorOpen = false);
    if (result != null) widget.onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      child: Container(
        decoration: const BoxDecoration(
          color: FinanceColors.cardSubtle,
          border: Border(
            top: BorderSide(color: FinanceColors.divider, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(8, 5, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text(
                  'Dinero',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: FinanceColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: FinanceColors.card,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: FinanceColors.divider, width: 1),
                  ),
                  child: const Text(
                    'COP',
                    style: TextStyle(
                      fontFamily: TerminalTheme.monoFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: FinanceColors.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const Spacer(),
                Text(widget.targetLabel, style: FinanceTextStyles.muted),
                IconButton(
                  key: const ValueKey('keypad_close'),
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, size: 18),
                  color: FinanceColors.textSecondary,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  tooltip: 'Cerrar teclado',
                ),
              ],
            ),
            const SizedBox(height: 2),
            _row(context, [
              _KeyButton(
                key: const ValueKey('keypad_1'),
                label: '1',
                onTap: () => _digit('1'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_2'),
                label: '2',
                onTap: () => _digit('2'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_3'),
                label: '3',
                onTap: () => _digit('3'),
              ),
              _RepeatBackspaceButton(
                key: const ValueKey('keypad_backspace'),
                onDelete: _backspace,
              ),
            ]),
            _row(context, [
              _KeyButton(
                key: const ValueKey('keypad_4'),
                label: '4',
                onTap: () => _digit('4'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_5'),
                label: '5',
                onTap: () => _digit('5'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_6'),
                label: '6',
                onTap: () => _digit('6'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_minus'),
                label: '−',
                onTap: _minus,
              ),
            ]),
            _row(context, [
              _KeyButton(
                key: const ValueKey('keypad_7'),
                label: '7',
                onTap: () => _digit('7'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_8'),
                label: '8',
                onTap: () => _digit('8'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_9'),
                label: '9',
                onTap: () => _digit('9'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_calculator'),
                icon: Icons.calculate_outlined,
                onTap: () => _openCalculator(context),
              ),
            ]),
            _row(context, [
              const SizedBox(height: 46),
              _KeyButton(
                key: const ValueKey('keypad_0'),
                label: '0',
                onTap: () => _digit('0'),
              ),
              _KeyButton(
                key: const ValueKey('keypad_decimal'),
                label: '.',
                onTap: _decimal,
              ),
              _KeyButton(
                key: const ValueKey('keypad_done'),
                label: 'Finalizar',
                fontSize: 11,
                background: widget.accentColor,
                foreground: _accentForeground,
                onTap: widget.onDone,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, List<Widget> children) {
    return Row(
      children: [
        for (final child in children)
          Expanded(
            child: Padding(padding: const EdgeInsets.all(3), child: child),
          ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    super.key,
    this.label,
    this.icon,
    this.onTap,
    this.onTapDown,
    this.onTapUp,
    this.onTapCancel,
    this.background,
    this.foreground,
    this.fontSize = 18,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;
  final GestureTapDownCallback? onTapDown;
  final GestureTapUpCallback? onTapUp;
  final GestureTapCancelCallback? onTapCancel;
  final Color? background;
  final Color? foreground;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? FinanceColors.textPrimary;

    return Material(
      color: background ?? FinanceColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(
          color: background == null
              ? FinanceColors.divider
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onTapDown: onTapDown,
        onTapUp: onTapUp,
        onTapCancel: onTapCancel,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: icon != null
              ? Icon(icon, size: 21, color: fg)
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label!,
                    style: TextStyle(
                      fontFamily: TerminalTheme.monoFamily,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Borrado rápido: un toque borra un carácter; mantener pulsado repite
/// el borrado sin exigir taps individuales.
class _RepeatBackspaceButton extends StatefulWidget {
  const _RepeatBackspaceButton({super.key, required this.onDelete});

  final VoidCallback onDelete;

  @override
  State<_RepeatBackspaceButton> createState() => _RepeatBackspaceButtonState();
}

class _RepeatBackspaceButtonState extends State<_RepeatBackspaceButton> {
  Timer? _timer;

  void _start(TapDownDetails details) {
    widget.onDelete();
    _timer = Timer(const Duration(milliseconds: 450), () {
      _timer = Timer.periodic(
        const Duration(milliseconds: 70),
        (_) => widget.onDelete(),
      );
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Borrar',
      child: _KeyButton(
        icon: Icons.backspace_outlined,
        onTapDown: _start,
        onTapUp: (_) => _stop(),
        onTapCancel: _stop,
      ),
    );
  }
}

class _CalculatorSheet extends StatefulWidget {
  const _CalculatorSheet({required this.initial, required this.accentColor});

  final String initial;
  final Color accentColor;

  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  late String _expression;
  String? _message;

  @override
  void initState() {
    super.initState();
    _expression = evaluateFinanceExpression(widget.initial) == null
        ? ''
        : widget.initial;
    HardwareKeyboard.instance.addHandler(_onCalculatorKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onCalculatorKey);
    super.dispose();
  }

  bool _onCalculatorKey(KeyEvent event) {
    if (!mounted) return false;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;

    final key = event.logicalKey;
    String? digit;
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      digit = '0';
    } else if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      digit = '1';
    } else if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      digit = '2';
    } else if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      digit = '3';
    } else if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      digit = '4';
    } else if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      digit = '5';
    } else if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      digit = '6';
    } else if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      digit = '7';
    } else if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      digit = '8';
    } else if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
      digit = '9';
    } else if (event.character != null && RegExp(r'^[0-9]$').hasMatch(event.character!)) {
      digit = event.character;
    }
    if (digit != null) {
      _append(digit);
      return true;
    }

    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.comma ||
        key == LogicalKeyboardKey.numpadDecimal ||
        event.character == '.' ||
        event.character == ',') {
      _append('.');
      return true;
    }
    if (key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd ||
        event.character == '+') {
      _append('+');
      return true;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract ||
        event.character == '-') {
      _append('-');
      return true;
    }
    if (key == LogicalKeyboardKey.asterisk ||
        key == LogicalKeyboardKey.numpadMultiply ||
        event.character == '*') {
      _append('*');
      return true;
    }
    if (key == LogicalKeyboardKey.slash ||
        key == LogicalKeyboardKey.numpadDivide ||
        event.character == '/') {
      _append('/');
      return true;
    }
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadEqual ||
        event.character == '=') {
      _equals();
      return true;
    }
    if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      _backspace();
      return true;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      _use();
      return true;
    }
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return true;
    }
    return false;
  }

  void _append(String token) {
    setState(() {
      if (_expression.length < 30) _expression = '$_expression$token';
      _message = null;
    });
  }

  void _backspace() {
    if (_expression.isEmpty) return;
    setState(() {
      _expression = _expression.substring(0, _expression.length - 1);
      _message = null;
    });
  }

  void _clear() {
    setState(() {
      _expression = '';
      _message = null;
    });
  }

  void _equals() {
    final value = evaluateFinanceExpression(_expression);
    if (value == null) {
      setState(() => _message = 'Expresión inválida');
      return;
    }
    setState(() {
      _expression = _plain(value);
      _message = '= ${FinanceFormatters.formatMoney(value)}';
    });
  }

  void _use() {
    final value = evaluateFinanceExpression(_expression);
    if (value == null) {
      setState(() => _message = 'Expresión inválida');
      return;
    }
    Navigator.of(context).pop(_plain(value));
  }

  String _plain(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  Color get _accentForeground => widget.accentColor.computeLuminance() > 0.6
      ? FinanceColors.background
      : Colors.white;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.82,
      child: Material(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Calculadora',
                        style: FinanceTextStyles.sectionTitle,
                      ),
                      const Spacer(),
                      IconButton(
                        key: const ValueKey('calc_close'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, size: 18),
                        color: FinanceColors.textSecondary,
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: FinanceColors.cardSubtle,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(
                        color: FinanceColors.cardBorder,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _expression.isEmpty
                              ? '0'
                              : formatFinanceInput(_expression),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FinanceTextStyles.amountLarge.copyWith(
                            fontSize: 26,
                          ),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _message!,
                            style: FinanceTextStyles.caption.copyWith(
                              color: _message == 'Expresión inválida'
                                  ? FinanceColors.expense
                                  : FinanceColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.65,
                    children: [
                      _calcKey('C', _clear, keyName: 'calc_C'),
                      _calcKey('⌫', _backspace, keyName: 'calc_backspace'),
                      _calcKey('÷', () => _append('/'), keyName: 'calc_divide'),
                      _calcKey(
                        '×',
                        () => _append('*'),
                        keyName: 'calc_multiply',
                      ),
                      _calcKey('7', () => _append('7'), keyName: 'calc_7'),
                      _calcKey('8', () => _append('8'), keyName: 'calc_8'),
                      _calcKey('9', () => _append('9'), keyName: 'calc_9'),
                      _calcKey('−', () => _append('-'), keyName: 'calc_minus'),
                      _calcKey('4', () => _append('4'), keyName: 'calc_4'),
                      _calcKey('5', () => _append('5'), keyName: 'calc_5'),
                      _calcKey('6', () => _append('6'), keyName: 'calc_6'),
                      _calcKey('+', () => _append('+'), keyName: 'calc_plus'),
                      _calcKey('1', () => _append('1'), keyName: 'calc_1'),
                      _calcKey('2', () => _append('2'), keyName: 'calc_2'),
                      _calcKey('3', () => _append('3'), keyName: 'calc_3'),
                      _calcKey(
                        '=',
                        _equals,
                        keyName: 'calc_equals',
                        background: FinanceColors.buttonSecondary,
                      ),
                      _calcKey('0', () => _append('0'), keyName: 'calc_0'),
                      _calcKey(
                        '.',
                        () => _append('.'),
                        keyName: 'calc_decimal',
                      ),
                      _calcKey('00', () => _append('00'), keyName: 'calc_00'),
                      _calcKey(
                        'Usar',
                        _use,
                        keyName: 'calc_use',
                        background: widget.accentColor,
                        foreground: _accentForeground,
                        fontSize: 12,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _calcKey(
    String label,
    VoidCallback onTap, {
    required String keyName,
    Color? background,
    Color? foreground,
    double fontSize = 18,
  }) {
    return _KeyButton(
      key: ValueKey(keyName),
      label: label,
      onTap: onTap,
      background: background,
      foreground: foreground,
      fontSize: fontSize,
    );
  }
}
