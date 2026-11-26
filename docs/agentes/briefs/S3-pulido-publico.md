# Brief S3 · Pulido antes de publicar (login, permiso de recordatorios, títulos)

- **Rama:** `fix/pulido-publico` · **Worktree:** `~/Desktop/Projects/worktrees/slay-fix-pulido-publico` · **Base:** `release/v1.0.0`
- **Lee primero:** `AGENTS.md` (reglas obligatorias).
- **Objetivo:** que una persona que instala la APK pública no vea botones que no hacen nada y que sus recordatorios de tareas suenen en Android 13+.

## Contexto (por qué)

1. **Botón "GitHub" decorativo en el login.** `lib/features/auth/login_screen.dart` (~línea 334-340) pinta el separador `_DividerWithLabel('o continua con')` y `_GithubButton()` (clase en ~línea 598-626). No hay inicio de sesión con GitHub: el botón no tiene acción y engaña.
2. **Los recordatorios no piden el permiso de notificaciones.** En Android 13+ (API 33) sin `POST_NOTIFICATIONS` concedido, los recordatorios programados no se muestran. Hoy el permiso solo se pide al iniciar una sesión de Foco (`lib/features/pomodoro/focus_controller.dart` ~línea 148, `LocalNotifications.instance.requestPermission()`), nunca al crear o editar una tarea con recordatorio. Un usuario que nunca usa Foco nunca recibe sus recordatorios.
   - El recordatorio se elige en el diálogo de creación rápida de `lib/features/home/home_shell.dart` (~línea 279-369) y en `lib/widgets/edit_task_dialog.dart`.
   - `LocalNotifications.requestPermission()` ya existe en `lib/notifications/local_notifications.dart` (~línea 62-70) y en Android no muestra nada si el permiso ya está concedido; en otras plataformas devuelve `true`.
3. **Permiso duplicado.** `android/app/src/main/AndroidManifest.xml` declara `android.permission.POST_NOTIFICATIONS` dos veces (líneas 7 y 21).
4. **Título de ventana "slay_flutter"** en escritorio: `linux/runner/my_application.cc` (líneas 43 y 47) y `windows/runner/main.cpp` (línea 30).
5. **Mezcla de idiomas:** el tooltip "Enviar a Focus" en `lib/widgets/task_card.dart` (~línea 245); la pantalla se llama "Foco".

## Archivos permitidos

- `lib/features/auth/login_screen.dart`
- `lib/features/home/home_shell.dart` (solo el flujo del recordatorio del diálogo de creación)
- `lib/widgets/edit_task_dialog.dart` (solo el flujo del recordatorio)
- `lib/widgets/task_card.dart` (solo el tooltip)
- `android/app/src/main/AndroidManifest.xml` (solo quitar el permiso duplicado)
- `linux/runner/my_application.cc`, `windows/runner/main.cpp` (solo el título)
- `test/` (**nuevos** archivos de prueba si los necesitas; no modifiques pruebas existentes salvo para el texto del tooltip)

## Qué hacer

1. **Login:** quita el separador "o continua con", el `_GithubButton()` y la clase `_GithubButton`. Conserva `_DividerWithLabel` solo si se usa en otro lugar; si no, quítala también. Deja el espaciado vertical coherente con el resto de la tarjeta.
2. **Permiso de recordatorios:** cuando el usuario **confirma un recordatorio** (eligió fecha y hora) en el diálogo de creación de `home_shell.dart` y en `edit_task_dialog.dart`, llama a `await LocalNotifications.instance.requestPermission()` antes de guardar. Sin recordatorio no se pide nada. No cambies `local_notifications.dart` ni `reminder_manager.dart`. Si el permiso se niega, la tarea se guarda igual (el permiso es para el aviso, no para la tarea): no muestres errores inventados ni silencies excepciones con `catch (_) {}`.
3. **Manifest:** deja una sola declaración de `POST_NOTIFICATIONS`.
4. **Títulos:** `"slay_flutter"` → `"Slay"` en Linux (las dos llamadas) y Windows (`L"Slay"`).
5. **Tooltip:** `'Enviar a Focus'` → `'Enviar a Foco'` (actualiza la prueba que lo busque, si existe: `grep -rn "Enviar a Focus" test/`).

## Criterios de aceptación

- [ ] `grep -rn "_GithubButton\|'GitHub'\|o continua con" lib/` no devuelve nada.
- [ ] `grep -c "POST_NOTIFICATIONS" android/app/src/main/AndroidManifest.xml` devuelve `1`.
- [ ] `grep -rn "slay_flutter\"" linux/runner/my_application.cc windows/runner/main.cpp` no devuelve nada.
- [ ] `grep -rn "Enviar a Focus" lib/ test/` no devuelve nada.
- [ ] En el diff se ve `requestPermission()` dentro de la rama "hay recordatorio" de ambos diálogos, y no en la rama sin recordatorio.
- [ ] `git diff --stat release/v1.0.0` solo muestra archivos permitidos.
- [ ] `flutter analyze --no-pub` sin problemas.

## Qué se probará en el entorno real (lo hace el humano)

- Login sin el botón GitHub.
- Con la app recién instalada en Android 13+: crear una tarea con recordatorio para dentro de 2 minutos → aparece el diálogo del sistema pidiendo notificaciones → al conceder, el recordatorio suena.
- En Linux, la ventana se titula "Slay".
