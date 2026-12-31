import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Carpeta de la DB en desarrollo. `run.sh` la pasa con
/// `--dart-define=SLAY_DB_DIR=<proyecto>/.dev-data` al correr en Linux,
/// para que las pruebas no toquen los datos de la app instalada.
const _devDbDir = String.fromEnvironment('SLAY_DB_DIR');

const _dbFileName = 'slay.db';

/// Base en archivo para Android, Linux y Windows.
QueryExecutor openSlayConnection() {
  return LazyDatabase(() async {
    final file = await _resolveDbFile();
    return NativeDatabase.createInBackground(file);
  });
}

/// Resuelve dónde vive `slay.db`:
/// - Desarrollo (`SLAY_DB_DIR` definido): dentro del proyecto.
/// - App instalada: carpeta de datos de la app
///   (Linux: `~/.local/share/com.y0ner.slay_flutter/`; Android: privada).
Future<File> _resolveDbFile() async {
  if (_devDbDir.isNotEmpty) {
    final dir = await Directory(_devDbDir).create(recursive: true);
    return File(p.join(dir.path, _dbFileName));
  }

  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, _dbFileName));
  await _migrateLegacyDb(file);
  return file;
}

/// Versiones anteriores guardaban la DB en la carpeta de documentos
/// (en Linux, `~/Documents/slay.db`). Si existe y la nueva aún no,
/// la movemos para no perder datos ni operaciones pendientes.
Future<void> _migrateLegacyDb(File target) async {
  if (await target.exists()) return;
  try {
    final legacyDir = await getApplicationDocumentsDirectory();
    final legacy = File(p.join(legacyDir.path, _dbFileName));
    if (p.equals(legacy.path, target.path) || !await legacy.exists()) return;

    // Incluye los archivos auxiliares de SQLite si los hubiera.
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final src = File('${legacy.path}$suffix');
      if (!await src.exists()) continue;
      final dst = '${target.path}$suffix';
      try {
        await src.rename(dst);
      } on FileSystemException {
        // `rename` falla entre sistemas de archivos distintos.
        await src.copy(dst);
        await src.delete();
      }
    }
  } catch (_) {
    // Si la migración falla, la app arranca con una DB nueva y se
    // vuelve a hidratar desde Supabase; no bloqueamos el arranque.
  }
}
