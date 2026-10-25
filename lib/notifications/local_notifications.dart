import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Wrapper sobre `flutter_local_notifications` que centraliza
/// el scheduling, la cancelación y la inicialización multiplataforma.
///
/// En Android, Linux y Windows los recordatorios funcionan
/// de forma idéntica a como lo hacían con `AlarmManager.setAlarmClock`.
class LocalNotifications {
  LocalNotifications._();
  static final LocalNotifications instance = LocalNotifications._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// ¿El plugin soporta programar alarmas del SO (zonedSchedule)?
  ///
  /// flutter_local_notifications 17.x sólo implementa zonedSchedule en
  /// Android/iOS/macOS; en Linux (y Windows) la llamada termina en
  /// `throw UnimplementedError` y la notificación NUNCA se agenda — era
  /// la causa del "en Linux no avisa cuando termina el intervalo".
  ///
  /// En esas plataformas el run de foco vive en un proceso vivo (app
  /// desktop abierta aunque esté minimizada), así que el controller
  /// muestra la notificación INMEDIATA justo al terminar cada fase
  /// (ver `FocusRunNotifier._notifyNow` y `showNotification`).
  static bool get scheduledAlarmsSupported {
    if (kIsWeb) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => true,
      _ => false,
    };
  }

  bool _initialized = false;

  /// Inicializa el plugin con los canales y opciones para cada plataforma.
  Future<void> init() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const linuxInit = LinuxInitializationSettings(
      defaultActionName: 'Abrir',
    );
    const settings = InitializationSettings(
      android: androidInit,
      linux: linuxInit,
    );

    try {
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (e) {
      debugPrint('LocalNotifications init falló: $e');
    }
  }

  /// Solicita permiso para mostrar notificaciones (Android 13+ y similares).
  Future<bool> requestPermission() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true; // En otras plataformas asumimos concedido.
  }

  /// Programa un recordatorio.
  ///
  /// Si la hora ya pasó, no agenda nada y devuelve false.
  Future<bool> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (!_initialized) await init();
    if (when.isBefore(DateTime.now())) return false;

    final scheduled = tz.TZDateTime.from(when, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'slay_reminders',
      'Recordatorios',
      channelDescription: 'Recordatorios de tareas programadas.',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
    );
    const linuxDetails = LinuxNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      linux: linuxDetails,
    );

    // Android 12+ (API 31): si el usuario negó el permiso de "alarmas y
    // recordatorios exactos", zonedSchedule con exactAllowWhileIdle
    // lanza y la notificación NUNCA se programa. Fallback: reintentar
    // con modo inexacto (puede atrasarse minutos por doze, pero suena).
    const exactModes = [
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];
    for (final (i, mode) in exactModes.indexed) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        return true;
      } catch (e) {
        if (i == exactModes.length - 1) {
          debugPrint('scheduleReminder falló: $e');
          return false;
        }
        debugPrint('scheduleReminder ($mode) falló, reintentando inexacto: $e');
      }
    }
    return false;
  }

  Future<void> cancel(int id) async {
    // Inicialización lazy por si cancel() se llama antes de schedule
    // (caso: dispose de PomodoroScreen sin sesión activa).
    try {
      if (!_initialized) await init();
      await _plugin.cancel(id);
    } catch (e) {
      // Cancelar no debe romper nunca el flujo del caller (ej. toggle de
      // una tarea cuando el plugin no está listo).
      debugPrint('LocalNotifications.cancel falló: $e');
    }
  }
  Future<void> cancelAll() async {
    if (!_initialized) await init();
    return _plugin.cancelAll();
  }

  /// Programa una notificación para el fin de un pomodoro. Si el
  /// momento ya pasó, devuelve false sin agendar.
  ///
  /// Usa un canal separado ("Pomodoro") para no mezclarse con
  /// recordatorios. El id debe ser único por sesión activa (la app
  /// usa un id estable derivado del taskId para poder cancelarlo).
  Future<bool> scheduleSessionEnd({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (!_initialized) await init();
    if (when.isBefore(DateTime.now())) return false;

    final scheduled = tz.TZDateTime.from(when, tz.local);

    const details = _pomodoroDetails;

    // Mismo fallback que scheduleReminder (ver comentario ahí).
    const exactModes = [
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];
    for (final (i, mode) in exactModes.indexed) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        return true;
      } catch (e) {
        if (i == exactModes.length - 1) {
          debugPrint('scheduleSessionEnd falló: $e');
          return false;
        }
      }
    }
    return false;
  }

  /// Detalles compartidos del canal "Pomodoro" (programadas e inmediatas).
  static const _pomodoroDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'slay_pomodoro',
      'Pomodoro',
      channelDescription: 'Avisos cuando termina un pomodoro.',
      importance: Importance.high,
      priority: Priority.high,
    ),
    linux: LinuxNotificationDetails(
      urgency: LinuxNotificationUrgency.normal,
    ),
  );

  /// Muestra una notificación INMEDIATA (sin scheduling).
  ///
  /// La usa el run de foco en plataformas donde `zonedSchedule` no está
  /// implementado (Linux/Windows): el ticker wall-clock detecta el fin de
  /// fase y el aviso se muestra en ese instante, con el mismo canal
  /// "Pomodoro" que usa Android para la alarma programada.
  ///
  /// Nunca lanza: si no hay daemon de notificaciones (o el plugin no
  /// está disponible en la plataforma) sólo loguea. Perder un aviso no
  /// debe romper el run.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      if (!_initialized) await init();
      await _plugin.show(id, title, body, _pomodoroDetails);
    } catch (e) {
      debugPrint('LocalNotifications.showNotification falló: $e');
    }
  }
}
