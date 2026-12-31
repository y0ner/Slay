import 'dart:js_interop';

import 'package:flutter/widgets.dart';

@JS('slaySafeArea')
external JSArray<JSNumber>? _slaySafeArea();

/// Lee `env(safe-area-inset-*)` con la función que define `web/index.html`.
EdgeInsets readCssSafeAreaInsets() {
  final values = _slaySafeArea()?.toDart;
  if (values == null || values.length != 4) return EdgeInsets.zero;
  return EdgeInsets.fromLTRB(
    values[3].toDartDouble,
    values[0].toDartDouble,
    values[1].toDartDouble,
    values[2].toDartDouble,
  );
}
