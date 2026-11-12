import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/task.dart';
import 'calendar_service.dart';
import 'local_notifications.dart';

/// Gestor unificado de recordatorios: notificaciones locales programadas
/// con flutter_local_notifications + eventos con alarma en el calendario
/// del dispositivo (que en Android fluyen a Google Calendar).
///
/// **El plugin device_calendar es 100% local al dispositivo.** "Sincronizar
/// con Google Calendar" significa: escribir en el calendario local de la
/// cuenta Google del teléfono, y el sync real con la nube lo hace Android
/// por su cuenta. No hay API remota de Google Calendar en este proyecto.
///
/// Dos mecanismos dispara `scheduleTaskReminder`:
///
/// 1. **Notificación local** (la que suena en el teléfono): zonedSchedule
///    con alarma exacta (`exactAllowWhileIdle`).
/// 2. **Evento de calendario** con alarma a la hora exacta (más una
///    previa a los -10 min): la dispara el sistema operativo, sobrevive
///    reinicios y es visible/editable en la app de Calendario.
///
/// Corrección de la reintegración: esta clase existía pero NADIE la
/// llamaba — el commit del calendar-sync creó ReminderManager con
/// persistencia de eventId, pero ningún caller conectó create/update/
/// toggle/delete de tareas con `scheduleTaskReminder`. Resultado: los
/// recordatorios de tareas nunca se programaban, mientras que el botón
/// "Probar recordatorio" (que escribe DIRECTO al calendario vía
/// `CalendarService.createTestReminder`) sí funcionaba. De ahí la
/// asimetría exacta que reportó el usuario.
class ReminderManager {
  ReminderManager._();
  static final ReminderManager instance = ReminderManager._();

  /// Id de notificación local derivado del id de la tarea (estable:
  /// cancelar/re-programar siempre operan sobre la misma alarma).
  int notifIdFor(String taskId) => taskId.hashCode.abs() % 2147483647;

  /// Clave de dedupe para la notificación local: (taskId, hora). Cambiar
  /// la hora del recordatorio produce otra clave → se re-programa.
  String scheduledKeyFor(String taskId, DateTime reminder) =>
      '$_kScheduledPrefix$taskId|${reminder.toIso8601String()}';

  // ── Persistencia local (SharedPreferences) ────────────────
  //
  //  - eventId/calendarId: mapeo tarea → evento en el calendario, para
  //    actualizar el MISMO evento al editar (sin duplicados) y borrarlo
  //    al eliminar/completar la tarea.
  //  - scheduled: set de claves (taskId|hora) ya programadas en esta
  //    instalación, para no re-agendar en cada arranque (en MIUI/One UI
  //    re-agendar puede APILAR alarmas en vez de reemplazarlas).
  static const _kEventPrefix = 'calendar_task_event_';
  static const _kCalendarPrefix = 'calendar_task_calendar_';
  static const _kScheduledPrefix = 'calendar_task_scheduled_';

  Future<String?> _getStoredEventId(String taskId) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('$_kEventPrefix$taskId');
  }

  Future<String?> _getStoredCalendarId(String taskId) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('$_kCalendarPrefix$taskId');
  }

  Future<void> _storeEventRef(String taskId, CalendarEventRef ref) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('$_kEventPrefix$taskId', ref.eventId);
    await p.setString('$_kCalendarPrefix$taskId', ref.calendarId);
  }

  Future<void> _clearEventRef(String taskId) async {
    final p = await SharedPreferences.getInstance();
    await p.remove('$_kEventPrefix$taskId');
    await p.remove('$_kCalendarPrefix$taskId');
  }

  Future<bool> _wasScheduled(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(key) ?? false;
  }

  Future<void> _markScheduled(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, true);
  }

  /// Limpia TODO el rastro (notificación + evento de calendario +
  /// refs en prefs) de tareas que ya no existen en la lista actual —
  /// p.ej. borradas desde OTRO dispositivo mientras esta instalación
  /// estaba cerrada, o cuya alarma quedó huérfana tras un force stop.
  ///
  /// Se llama desde `syncAllReminders` con los ids vigentes. Los
  /// prefijos de prefs determinan qué buscar: refs de evento,
  /// calendario y claves de dedupe. Best-effort, sin lanzar.
  Future<void> _pruneDeletedTasks(Set<String> currentTaskIds) async {
    final p = await SharedPreferences.getInstance();
    final staleTaskIds = <String>{};
    for (final key in p.getKeys()) {
      for (final prefix in const [_kEventPrefix, _kCalendarPrefix, _kScheduledPrefix]) {
        if (!key.startsWith(prefix)) continue;
        // Las claves de dedupe llevan '|hora' al final; las refs de
        // evento/calendario son el id pelado.
        final taskId = key.substring(prefix.length).split('|').first;
        if (!currentTaskIds.contains(taskId)) staleTaskIds.add(taskId);
      }
    }
    for (final taskId in staleTaskIds) {
      try {
        await cancelTaskReminder(taskId);
      } catch (_) {
        // Best-effort: la poda nunca debe romper el batch.
      }
    }
  }

  // ── Batch: re-programar todo al arrancar / después de un sync ──
  //
  // flutter_local_notifications sobrevive reinicios, pero NO sobrevive
  // "forzar detención" ni reinstalación, y fabricantes como Xiaomi
  // eliminan alarmas de apps forzadas a detenerse. Re-programar en cada
  // arranque (barato gracias al dedupe) repara esos casos.
  Future<void> syncAllReminders(List<Task> tasks) async {
    try {
      await _pruneDeletedTasks(tasks.map((t) => t.id).toSet());
    } catch (_) {
      // Best-effort: la poda nunca debe romper el batch.
    }
    for (final task in tasks) {
      try {
        await scheduleTaskReminder(task);
      } catch (e) {
        debugPrint('ReminderManager.syncAllReminders(${task.id}): $e');
      }
    }
  }

  /// Programa (o reprograma) el recordatorio de una tarea: evento en el
  /// calendario con alarmas + notificación local a la hora exacta.
  ///
  /// Idempotente por diseño:
  ///  - Calendario: con eventId almacenado se ACTUALIZA el mismo evento.
  ///  - Notificación local: dedupe por (taskId, hora) — si ya está
  ///    programada no se toca. Editar la hora produce otra clave → se
  ///    re-programa (cancelando la alarma anterior primero).
  ///
  /// Con `reminder == null` o tarea completada, cancela todo (notificación
  /// + evento + mapeo). Nunca lanza: los fallos de calendario no bloquean
  /// la notificación local y viceversa.
  Future<void> scheduleTaskReminder(Task task) async {
    final reminder = task.reminder;
    if (reminder == null || task.isCompleted) {
      await cancelTaskReminder(task.id);
      return;
    }

    // 1. Calendario (si el sync está activado). Si falla, seguimos con
    //    la notificación local igual.
    await _syncCalendarEvent(task, reminder);

    // 2. Notificación local, sólo si está en el futuro.
    if (!reminder.isAfter(DateTime.now())) return;
    final key = scheduledKeyFor(task.id, reminder);
    if (await _wasScheduled(key)) return; // ya programada: dedupe
    await _scheduleLocalNotification(task, reminder);
  }

  /// Cancela el recordatorio local Y elimina el evento del calendario.
  ///
  /// Se llama al eliminar una tarea, al (des)completarla o al quitarle
  /// el recordatorio — en todos los casos la alarma previa ya no debe
  /// sonar y el evento no debe quedar huérfano. Limpiar también las
  /// claves de dedupe permite re-programar si la tarea vuelve a estar
  /// pendiente con la misma hora.
  Future<void> cancelTaskReminder(String taskId) async {
    try {
      await LocalNotifications.instance.cancel(notifIdFor(taskId));
    } catch (e) {
      debugPrint('ReminderManager cancel notif: $e');
    }

    String? eventId;
    String? calendarId;
    try {
      eventId = await _getStoredEventId(taskId);
      calendarId = await _getStoredCalendarId(taskId);
    } catch (_) {}

    if (eventId != null) {
      try {
        await CalendarService.instance
            .deleteReminderEvent(eventId, calendarId: calendarId);
      } catch (e) {
        debugPrint('ReminderManager delete event: $e');
      }
    }

    try {
      final p = await SharedPreferences.getInstance();
      await p.remove('$_kEventPrefix$taskId');
      await p.remove('$_kCalendarPrefix$taskId');
      final stale = p
          .getKeys()
          .where((k) => k.startsWith('$_kScheduledPrefix$taskId|'))
          .toList();
      for (final key in stale) {
        await p.remove(key);
      }
    } catch (_) {}
  }

  /// Crea o actualiza el evento de calendario de la tarea. Si el evento
  /// ya no existe (lo borraron a mano) limpia el mapeo para que el
  /// próximo intento cree uno nuevo en vez de fallar para siempre.
  Future<void> _syncCalendarEvent(Task task, DateTime reminder) async {
    try {
      final syncEnabled = await CalendarService.instance.isSyncEnabled();
      if (!syncEnabled) return;

      final existingEventId = await _getStoredEventId(task.id);
      final ref = await CalendarService.instance.syncReminderEvent(
        title: task.title,
        reminderTime: reminder,
        description: 'Tarea programada en Slay',
        existingEventId: existingEventId,
        existingCalendarId:
            existingEventId != null ? await _getStoredCalendarId(task.id) : null,
      );
      if (ref != null) {
        await _storeEventRef(task.id, ref);
      } else if (existingEventId != null) {
        await _clearEventRef(task.id);
      }
    } catch (e) {
      // Si falla el calendario igual programamos la notificación local.
      debugPrint('ReminderManager calendar sync: $e');
    }
  }

  Future<void> _scheduleLocalNotification(Task task, DateTime reminder) async {
    // Cancel explícito antes de programar: en MIUI/One UI re-agendar con
    // el mismo id puede APILAR una segunda alarma en vez de reemplazarla.
    try {
      await LocalNotifications.instance.cancel(notifIdFor(task.id));
    } catch (_) {}
    final ok = await LocalNotifications.instance.scheduleReminder(
      id: notifIdFor(task.id),
      title: 'Recordatorio: ${task.title}',
      body: 'Es hora de realizar tu tarea pendiente en Slay.',
      when: reminder,
    );
    if (ok) {
      await _markScheduled(scheduledKeyFor(task.id, reminder));
    }
  }
}
