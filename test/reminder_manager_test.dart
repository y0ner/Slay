import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:slay_flutter/data/models/task.dart';
import 'package:slay_flutter/notifications/reminder_manager.dart';

/// Regresión del bug "los recordatorios de tareas no funcionan":
/// ReminderManager existía pero NADIE lo llamaba (el botón "Probar
/// recordatorio" de Ajustes escribe directo al calendario y por eso sí
/// funcionaba). Estos tests fijan el contrato del manager:
///
///  1. Nunca lanza (los callers lo invocan fire-and-forget).
///  2. `reminder == null` / tarea completada → cancela y limpia TODO el
///     estado (ref de evento + claves de dedupe).
///  3. syncAllReminders poda las claves de tareas borradas y no duplica
///     estado para tareas vivas.
///
/// Los plugins nativos no existen en el entorno de test (MissingPlugin-
/// Exception), y justo por eso los tests también verifican que los
/// fallos de plugin quedan absorbidos.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const kEventPrefix = 'calendar_task_event_';
  const kCalendarPrefix = 'calendar_task_calendar_';
  const kScheduledPrefix = 'calendar_task_scheduled_';

  const taskConRem = 'task-con-rem';
  const tareaHecha = 'tarea-hecha';

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Task taskWithReminder(String id, DateTime reminder) => Task(
        id: id,
        title: 'Tarea $id',
        status: 'pendiente',
        reminder: reminder,
      );

  test('reminder null cancela y limpia refs de evento + claves de dedupe',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$kEventPrefix$taskConRem', 'evt-123');
    await prefs.setString('$kCalendarPrefix$taskConRem', 'cal-1');
    await prefs.setBool('$kScheduledPrefix$taskConRem|2026-01-01T10:00:00.000', true);

    // No debe lanzar aunque los plugins nativos no existan.
    await ReminderManager.instance
        .scheduleTaskReminder(const Task(id: taskConRem, title: 'x', status: 'pendiente'));

    expect(prefs.getString('$kEventPrefix$taskConRem'), isNull);
    expect(prefs.getString('$kCalendarPrefix$taskConRem'), isNull);
    expect(
        prefs.getKeys().any((k) => k.startsWith('$kScheduledPrefix$taskConRem|')),
        isFalse);
  });

  test('tarea completada cancela el recordatorio aunque tenga reminder',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$kEventPrefix$tareaHecha', 'evt-456');
    final future = DateTime.now().add(const Duration(hours: 2));

    await ReminderManager.instance.scheduleTaskReminder(Task(
      id: tareaHecha,
      title: 'Terminada',
      status: 'completado',
      reminder: future,
    ));

    expect(prefs.getString('$kEventPrefix$tareaHecha'), isNull);
  });

  test('reminder en el pasado no lanza ni marca nada', () async {
    final prefs = await SharedPreferences.getInstance();
    final past = DateTime.now().subtract(const Duration(hours: 3));

    await ReminderManager.instance
        .scheduleTaskReminder(taskWithReminder('tareaPasada', past));

    expect(
        prefs.getKeys().any((k) => k.startsWith('${kScheduledPrefix}tareaPasada|')),
        isFalse);
  });

  test('cancelTaskReminder elimina ref de evento y claves de dedupe',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${kEventPrefix}tareaX', 'evt-789');
    await prefs.setString('${kCalendarPrefix}tareaX', 'cal-2');
    await prefs.setBool('${kScheduledPrefix}tareaX|2026-05-05T08:00:00.000', true);

    await ReminderManager.instance.cancelTaskReminder('tareaX');

    expect(prefs.getString('${kEventPrefix}tareaX'), isNull);
    expect(prefs.getString('${kCalendarPrefix}tareaX'), isNull);
    expect(
        prefs.getKeys().any((k) => k.startsWith('${kScheduledPrefix}tareaX|')),
        isFalse);
  });

  test('syncAllReminders poda TODO el rastro de tareas borradas', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${kScheduledPrefix}tareaBorrada|2026-03-03T09:00:00.000', true);
    await prefs.setBool('${kScheduledPrefix}tareaViva|2026-04-04T09:00:00.000', true);
    // Tarea borrada en OTRO dispositivo: aquí quedó la ref de evento.
    await prefs.setString('${kEventPrefix}tareaBorrada', 'evt-999');
    await prefs.setString('${kCalendarPrefix}tareaBorrada', 'cal-9');

    final future = DateTime.now().add(const Duration(days: 1));
    await ReminderManager.instance.syncAllReminders([
      taskWithReminder('tareaViva', future),
    ]);

    // El rastro de la tarea borrada se elimina (evento, calendario y
    // dedupe) — aunque los plugins nativos no existan en el test.
    expect(prefs.getString('${kEventPrefix}tareaBorrada'), isNull);
    expect(prefs.getString('${kCalendarPrefix}tareaBorrada'), isNull);
    expect(
        prefs.getKeys()
            .any((k) => k.startsWith('${kScheduledPrefix}tareaBorrada|')),
        isFalse);
    // La tarea viva conserva su flag de dedupe (no se re-agenda).
    expect(
        prefs.getKeys().any((k) => k.startsWith('${kScheduledPrefix}tareaViva|')),
        isTrue);
  });

  test('syncAllReminders con lista vacía limpia todo y no lanza', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${kEventPrefix}huerfana', 'evt-1');
    await prefs.setBool('${kScheduledPrefix}huerfana|2026-01-01T10:00:00.000', true);

    await ReminderManager.instance.syncAllReminders(const []);

    expect(prefs.getString('${kEventPrefix}huerfana'), isNull);
    expect(
        prefs.getKeys().any((k) => k.startsWith('${kScheduledPrefix}huerfana|')),
        isFalse);
  });
}
