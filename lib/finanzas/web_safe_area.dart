import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'safe_area_insets_stub.dart'
    if (dart.library.js_interop) 'safe_area_insets_web.dart';

/// Aporta a [MediaQuery] las zonas seguras del iPhone (isla/muesca y barra
/// de inicio). El motor web de Flutter siempre las informa en cero, así que
/// `SafeArea` no protegería nada sin este envoltorio.
class WebSafeArea extends StatelessWidget {
  const WebSafeArea({super.key, required this.child, this.readInsets});

  final Widget child;

  /// Solo para pruebas.
  final EdgeInsets Function()? readInsets;

  @override
  Widget build(BuildContext context) {
    // Depender de MediaQuery relee las zonas al girar o abrir el teclado.
    final data = MediaQuery.of(context);
    final css = (readInsets ?? readCssSafeAreaInsets)();
    final view = EdgeInsets.fromLTRB(
      math.max(data.viewPadding.left, css.left),
      math.max(data.viewPadding.top, css.top),
      math.max(data.viewPadding.right, css.right),
      math.max(data.viewPadding.bottom, css.bottom),
    );
    return MediaQuery(
      data: data.copyWith(
        viewPadding: view,
        // Con el teclado abierto la barra de inicio queda debajo de él.
        padding: view.copyWith(
          bottom: math.max(0, view.bottom - data.viewInsets.bottom),
        ),
      ),
      child: child,
    );
  }
}
