import 'package:flutter_test/flutter_test.dart';
import 'package:slay_flutter/data/models/task.dart';

/// Supabase devuelve las fechas de `tasks`/`subtasks` con "+00:00", pero la
/// app las escribió como hora de pared local sin zona. Deben volver como la
/// misma hora local, no como un instante UTC (si no, el recordatorio de las
/// 18:00 sonaría a las 13:00 en Colombia).
void main() {
  test('un recordatorio "+00:00" de Supabase vuelve como hora local de pared',
      () {
    final task = Task.fromJson({
      'id': 't1',
      'title': 'Pagar el recibo de la luz',
      'status': 'Pendiente',
      'date': '2026-11-25T00:00:00+00:00',
      'reminder': '2026-11-25T18:00:00+00:00',
    });

    expect(task.reminder!.isUtc, isFalse);
    expect(task.reminder, DateTime(2026, 11, 25, 18));
    expect(task.date, DateTime(2026, 11, 25));
  });

  test('ida y vuelta: lo que se escribe es la misma hora de pared', () {
    final reminder = DateTime(2026, 11, 25, 18, 30);
    final task = Task.fromJson({
      'id': 't2',
      'title': 'x',
      'reminder': '${reminder.toIso8601String().split('.').first}+00:00',
    });

    expect(task.reminder, reminder);
    expect(task.toJson()['reminder'], reminder.toIso8601String());
  });

  test('una fecha sin zona se respeta como local', () {
    final task = Task.fromJson({
      'id': 't3',
      'title': 'x',
      'reminder': '2026-11-25T09:15:00',
    });

    expect(task.reminder, DateTime(2026, 11, 25, 9, 15));
  });

  test('las subtareas usan la misma regla', () {
    final sub = SubTask.fromJson({
      'id': 's1',
      'task_id': 't1',
      'title': 'Integrales por partes',
      'reminder': '2026-11-26T07:00:00+00:00',
    });

    expect(sub.reminder, DateTime(2026, 11, 26, 7));
  });
}
