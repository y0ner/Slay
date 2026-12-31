import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Base local en el navegador (SQLite compilado a WebAssembly).
///
/// `sqlite3.wasm` y `drift_worker.js` se publican junto a la app (carpeta
/// `web/`) y deben corresponder a las versiones de `sqlite3` y `drift` del
/// `pubspec.lock`. Drift elige solo el mejor almacenamiento disponible.
QueryExecutor openSlayConnection() {
  return DatabaseConnection.delayed(
    Future(() async {
      final result = await WasmDatabase.open(
        databaseName: 'slay',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
      );
      return result.resolvedExecutor;
    }),
  );
}
