import 'focus_model.dart';

/// Textos de la notificación que avisa el FIN de la fase actual de un
/// run de foco (trabajo→descanso, descanso→trabajo o fin del run).
///
/// Puro y testeable: `FocusRunNotifier` lo usa tanto para PROGRAMAR la
/// alarma de fin de fase (Android/iOS/macOS, vía `zonedSchedule`) como
/// para mostrar el aviso INMEDIATO al terminar la fase (Linux/Windows,
/// donde el plugin no implementa `zonedSchedule` y no hay nada que
/// dispare la notificación por sí sola).
///
/// Antes cada caller armaba su texto a mano y se desincronizaban: en
/// Android el último intervalo agendaba "Descanso — {tarea}" aunque en
/// realidad el run terminaba ahí (no había ningún aviso de "terminaste
/// tu tarea" en NINGUNA plataforma).
class FocusPhaseNotification {
  const FocusPhaseNotification({required this.title, required this.body});

  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is FocusPhaseNotification &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(title, body);

  @override
  String toString() => 'FocusPhaseNotification($title | $body)';
}

/// Notificación que debe dispararse cuando TERMINA la fase actual de
/// [s] (el estado con la fase que está corriendo, no la siguiente).
FocusPhaseNotification phaseEndNotification(FocusRunState s) {
  if (s.phase.isWork) {
    // Último intervalo completado → fin del run, toca el wrap-up
    // (¿terminaste la tarea? sí/no). Este es el aviso de "terminaste".
    if (s.isLastWork) {
      return FocusPhaseNotification(
        title: 'Sesión completada — ${s.taskTitle}',
        body: 'Terminaste todos los intervalos de foco.',
      );
    }
    // Intervalo intermedio → toca descanso (si hay descansos).
    final next = s.phase.index + 2;
    final body = s.config.breakMinutes > 0
        ? 'Terminó el intervalo ${s.phase.index + 1}/${s.config.intervalCount}. '
            'Tomá ${s.config.breakMinutes} min.'
        : 'Terminó el intervalo ${s.phase.index + 1}/${s.config.intervalCount}. '
            'Arranca el intervalo $next/${s.config.intervalCount}.';
    return FocusPhaseNotification(
      title: 'Es hora de descansar — ${s.taskTitle}',
      body: body,
    );
  }

  // Fin de descanso → arranca el siguiente intervalo de trabajo.
  return FocusPhaseNotification(
    title: 'A trabajar — ${s.taskTitle}',
    body: 'Arranca el intervalo ${s.phase.index + 2}/${s.config.intervalCount}.',
  );
}
