# Brief S1 · README profesional (inglés + español), CONTRIBUTING, CHANGELOG y textos de tienda

- **Rama:** `docs/readme` · **Worktree:** `~/Desktop/Projects/worktrees/slay-docs-readme` · **Base:** `release/v1.0.0`
- **Lee primero:** `AGENTS.md`, `run.sh`, `pubspec.yaml`, `.env.example`, `supabase/migrations/` (solo para saber qué hace cada archivo), el `README.md` y el `CONTRIBUTING.md` actuales (contenido útil a conservar: setup de Supabase, troubleshooting, flujo de ramas).
- **Objetivo:** que el GitHub de Slay quede al nivel de proyectos como NewPipe: README claro, visual y completo, en inglés (`README.md`) y español (`README.es.md`).
- **Ejemplo terminado para imitar la calidad (no copiar el contenido):** el repo de Folio, del mismo autor. Tienes acceso de lectura a una copia en `/home/yoner/Desktop/Projects/folio/` (`README.md`, `README.es.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `fastlane/`). No escribas nada ahí.

## Datos del proyecto (el jefe los llena; el agente NO inventa nada)

- **Nombre / paquete / versión:** Slay · `com.y0ner.slay_flutter` · **1.0.0** (versionCode 1, `pubspec.yaml`).
- **Repo:** `https://github.com/y0ner/slay-flutter` · **Licencia:** GNU GPLv3 (archivo `LICENSE`).
- **Qué es (frase):** "Your day, your focus and your money in one place — a task manager with a focus timer and personal finances that syncs across devices and keeps working offline." (puedes pulirla sin cambiar el sentido). Frase del splash de la app: "Domina tu día" ("Own your day").
- **Plataformas:** Android (APK publicada). Linux y Windows desde el código fuente (`./run.sh linux`, `./run.sh install-linux`, `flutter run -d windows`).
- **Funciones verificadas en el código** (no agregues otras):
  - **My Day:** tareas cuya fecha o recordatorio es hoy; contador de pendientes; reordenar arrastrando; deslizar a la derecha para completar y a la izquierda para editar; tirar hacia abajo para refrescar.
  - **Tasks & categories:** categorías con 8 colores, crear/editar/borrar/reordenar; tareas por categoría; subtareas (crear, marcar, borrar); tareas completadas (reactivar o borrar para siempre); borrar en lote las tachadas de una categoría; tarjeta con número de orden, subtareas, fecha/recordatorio y tiempo de foco; copiar título; "Enviar a Foco".
  - **Focus (Pomodoro):** asistente de 3 pasos (minutos totales con atajos 5/15/30, intervalos 1-12, descanso 0-30 min) con resumen del tiempo real; fases trabajo→descanso automáticas; pausar, reanudar, saltar descanso, detener; el reloj usa la hora real y sobrevive al segundo plano y al cierre forzado; al terminar: tachar la tarea, pedir más tiempo o reiniciar; historial "Registro" agrupado por tarea (solo local); notificación persistente en Android (servicio en primer plano).
  - **Calendar:** vista Mes / 2 semanas / Semana, botón Hoy, días con tareas marcados y tareas del día elegido.
  - **Reminders (Android):** alarma exacta con respaldo inexacto; se reprograman al reiniciar el teléfono; sincronización opcional con un calendario del teléfono (eventos con aviso a la hora y 10 min antes; se borran al completar la tarea).
  - **Finances (siempre en tema oscuro):** ingresos, gastos y transferencias entre cuentas (con comisión); cuentas Efectivo/Banco/Tarjeta con saldo inicial (negativo para deudas), ocultar y ordenar; categorías con emoji (crear, editar, borrar, ordenar); teclado numérico propio con separador de miles y calculadora (+ − × ÷ con precedencia), compatible con teclado físico; vistas Diario / Calendario / Mensual; banner Ingresos / Gastos / Balance; búsqueda; filtros por cuenta, categoría y rango de fechas; selección múltiple con borrado en lote; estadísticas con torta por categoría y periodo (semana, mes, año o rango); estadísticas totales (saldo de 6 meses y barras ingresos vs. gastos); moneda COP (peso colombiano).
  - **Sync & offline:** cuenta con email y contraseña en Supabase; tareas y categorías se muestran primero desde la copia local y se actualizan en tiempo real; sin conexión los cambios de tareas, categorías y finanzas van a una cola local (SQLite/Drift) que se sube al reconectar; indicador de red ("sin internet · N pendientes" / "sincronizando…" / "sincronizado").
  - **Settings:** tema Sistema / Claro / Oscuro; tareas completadas; acerca de; cerrar sesión (borra los datos locales de Finanzas del dispositivo).
  - **Desktop:** barra inferior que reparte el ancho, lista compacta de categorías en Linux, ventana 1280×720, teclado físico en Finanzas.
- **Limitaciones conocidas (sección honesta "Known limitations"):** los recordatorios de tareas solo suenan en Android; las subtareas y el reordenar necesitan conexión; Finanzas solo maneja COP y no se actualiza en tiempo real (trae cambios al entrar, al reconectar o con "Sincronizar ahora"); la interfaz está solo en español y los selectores de fecha del sistema salen en inglés; se necesita crear una cuenta (gratuita) para usar la app.
- **Requisitos:** Android 7.0+ (minSdk 24, targetSdk 36) · **Tamaño de la APK:** {{TAMANO}} (arm64).
- **Permisos y por qué:** `INTERNET` y `ACCESS_NETWORK_STATE` (Supabase y detección de conexión); `POST_NOTIFICATIONS` (recordatorios y Foco); `SCHEDULE_EXACT_ALARM` y `USE_EXACT_ALARM` (recordatorios a la hora exacta); `RECEIVE_BOOT_COMPLETED` (reprogramar alarmas al reiniciar); `READ_CALENDAR` y `WRITE_CALENDAR` (sincronización opcional con el calendario del teléfono, solo si el usuario la activa); `FOREGROUND_SERVICE` y `FOREGROUND_SERVICE_SPECIAL_USE` (temporizador de Foco); `WAKE_LOCK` y `VIBRATE` (notificaciones).
- **Privacidad:** sin analítica, rastreo ni anuncios (no hay Firebase, Sentry, Crashlytics ni AdMob). La única conexión es a Supabase: email, tareas, categorías, subtareas y finanzas de la cuenta, protegidos con Row Level Security (cada usuario solo puede leer y escribir sus propias filas). Solo en el teléfono: historial y estado de Foco, tema, ajustes del calendario y la copia local/cola SQLite. Los eventos de calendario se escriben en el calendario local del teléfono.
- **Stack (versiones reales de `pubspec.lock`):** Flutter 3.47.1 (Dart ^3.8) · Riverpod 2.6.1 · go_router 14.8.1 · supabase_flutter 2.15.4 (Auth, Postgres + RLS, Realtime) · Drift 2.35.3 (SQLite local) · fl_chart 0.69.2 · table_calendar 3.1.3 · flutter_local_notifications 17.2.4 · device_calendar 4.3.3 · flutter_foreground_task 8.17.0 · connectivity_plus 6.1.5 · shared_preferences 2.5.3 · fuentes Geist Mono y Geist Pixel (SIL OFL).
- **Arquitectura (resumen para el README):** `lib/core` (router con guard de sesión, config de Supabase por `--dart-define`, tema "terminal cálida" con tokens en `ThemeExtension`), `lib/data` (modelos, repositorios, base Drift, servicio de sincronización y cola `pending_ops`), `lib/features/<pantalla>` (Finanzas en capas `data / domain / presentation`), `lib/notifications`, `lib/widgets`; `supabase/migrations/` (esquema y RLS); `bin/migrate.dart` (migración única desde Google Sheets).
- **Firma de la APK:** SHA-256 `57:DD:98:D3:9A:88:70:EF:23:6D:36:E8:62:23:A7:F0:0E:8C:C5:60:C8:5D:39:84:CC:E6:86:89:29:29:61:6D` (certificado `CN=Slay, OU=y0ner, C=CO`).
- **Descarga:** `https://github.com/y0ner/slay-flutter/releases/latest` (archivo `slay-v1.0.0-arm64.apk`) y también desde la web: `https://slay-tareas.vercel.app/slay-v1.0.0-arm64.apk`.
- **Sitio web:** `https://slay-tareas.vercel.app`.
- **Compilar desde el código:** `flutter pub get`; `dart run build_runner build --delete-conflicting-outputs`; crear un proyecto Supabase y correr en el SQL editor `001_init.sql`, `002_rls.sql`, `004_auto_user_id.sql`, `006_realtime_publication.sql` y `007_finance_module.sql` (003 y 005 son solo para la migración única desde Google Sheets); `cp .env.example .env` y poner `SUPABASE_URL` y `SUPABASE_ANON_KEY`; luego `./run.sh linux`, `./run.sh android`, `./run.sh apk` (APK release), `./run.sh build-linux`, `./run.sh install-linux`, `./run.sh test`, `./run.sh analyze`. Para firmar con una clave propia: `android/key.properties` (fuera de git) con `storeFile`, `storePassword`, `keyAlias`, `keyPassword`; sin él, el release se firma con la clave debug.
- **Cómo se construyó (sección "How it was built", breve y sin exagerar):** Slay reemplaza dos apps anteriores del autor (Android en Kotlin/Jetpack Compose y una versión de escritorio en Compose Multiplatform) con un único código Flutter. Se desarrolló con agentes de IA de programación bajo la dirección del autor, que actuó como líder técnico y revisor: el módulo de Finanzas lo implementó un agente DeepSeek en 7 capas (ramas `feature/finance-capa-0` a `-6`) a partir de una especificación escrita (`docs/desarrollo/guia-finanzas.md`); la preparación de esta versión la coordinó un agente jefe (Claude Code) con agentes trabajadores de Gemini, cada uno en su rama y con revisión antes de fusionar. Cada cambio se probó en un celular Android real y en Linux.
- **Commits:** imperativo, sin emoji, sin firma de autor (ni `Co-Authored-By` de IA). Ramas `fix/`, `feat/`, `chore/`, `docs/`; integración en `dev`, publicación en `main`; los agentes de IA siguen `AGENTS.md`.

## Imágenes (rutas fijas; el jefe las genera)

- `fastlane/metadata/android/en-US/images/icon.png` (512 px, ya existe) y `featureGraphic.png` (1024×500, la genera el jefe).
- `fastlane/metadata/android/en-US/images/phoneScreenshots/1.png … 8.png` en este orden:
  1. My Day (claro) · 2. Categorías (claro) · 3. Tareas de una categoría (claro) · 4. Foco en curso (claro) · 5. Calendario (claro) · 6. Finanzas · Transacciones (oscuro) · 7. Finanzas · Estadísticas (oscuro) · 8. My Day (oscuro).
- Las imágenes todavía no existen en tu worktree: enlázalas igual con esas rutas exactas.

## Archivos permitidos

- `README.md`, `README.es.md` (**nuevo**), `CONTRIBUTING.md`, `CHANGELOG.md` (**nuevo**, Keep a Changelog)
- `fastlane/metadata/android/{en-US,es-ES}/{title.txt,short_description.txt,full_description.txt,changelogs/1.txt}` (**nuevos**)

## Qué hacer

1. **README.md** (inglés; estructura tipo NewPipe, estilo propio y sobrio). Quita el banner de capsule-render y las insignias genéricas ("Estado", "Mantenimiento") del README actual.
   - Encabezado HTML centrado: ícono (`fastlane/metadata/android/en-US/images/icon.png`, ancho 120), `<h2>` "Slay", `<h4>` frase corta.
   - Botón shields.io grande "Download APK" (`style=for-the-badge`) a releases/latest. Insignias: release (`github/v/release/y0ner/slay-flutter`), licencia GPLv3, Android 7.0+, Flutter, Supabase y "no tracking". **Nada** de insignias de servicios que el proyecto no usa (F-Droid, Weblate, chat, CI…).
   - Selector de idioma `English · [Español](README.es.md)`.
   - Barra de anclas separada por `&bull;` (Screenshots · Features · Download · Privacy · Building · Contributing · License) y segunda barra (Website · Releases · Changelog).
   - Línea visible: "Current version: **1.0.0** — [release notes](CHANGELOG.md)".
   - Secciones: `## Screenshots` (gráfico destacado + 8 capturas de ancho 200 en filas de 4, con `alt`), `## Description`, `## Features` agrupadas (Tasks, Focus, Calendar & reminders, Finances, Sync & offline, Desktop), `## Known limitations`, `## Download & installation` con `### APK signing certificate` (huella en bloque de código y cómo verificarla con `apksigner verify --print-certs`), `## Permissions` (tabla permiso → para qué), `## Privacy`, `## Building from source` (incluye la configuración de Supabase y la tabla de troubleshooting útil del README actual, traducida), `## Tech stack & architecture`, `## How it was built`, `## Contributing`, `## Third-party` (fuentes Geist bajo SIL OFL y las librerías del stack), `## License` (GPLv3 con el aviso estándar corto).
2. **README.es.md:** misma estructura y contenido, traducción natural al español neutro (tuteo, no voseo).
3. **CONTRIBUTING.md** en inglés, al estilo del de Folio (con la nota inicial para agentes de IA que apunta a `AGENTS.md`): reportar bugs (pasos, versión de Android, si fue con o sin conexión), proponer cambios, entorno de desarrollo (`run.sh`, `.env`, build_runner), flujo de ramas (`fix/`, `feat/`, `chore/`, `docs/` desde `dev`, PR contra `dev`; `main` solo recibe lo probado en un celular real), estilo de commits (los del punto "Commits"), `flutter analyze` y `flutter test` antes del PR, nunca versionar `.env`, `android/key.properties`, `.jks` ni la `service_role`.
4. **CHANGELOG.md** (Keep a Changelog, Semantic Versioning, en inglés): `## [1.0.0] - 2026-11-25` con:
   - `### Added`: las funciones de arriba agrupadas (primera versión pública; reemplaza las apps Kotlin y Compose Desktop).
   - `### Changed`: release firmada con clave propia; licencia GPLv3; categorías y cuentas iniciales de Finanzas genéricas en español (Efectivo, Banco, Tarjeta; Salario, Comida, Transporte…); título de ventana "Slay" en Linux y Windows.
   - `### Fixed`: los recordatorios de tareas ahora piden el permiso de notificaciones en Android 13+; se quitó un botón "GitHub" del login que no hacía nada y un interruptor "Subcategorías" sin efecto en Finanzas; la pantalla de Finanzas ya no dice que los datos solo se guardan en el dispositivo.
   - Enlace al pie: `[1.0.0]: https://github.com/y0ner/slay-flutter/releases/tag/v1.0.0`.
5. **fastlane** en `en-US` y `es-ES`: `title.txt` ("Slay"), `short_description.txt` (≤ 80 caracteres), `full_description.txt` (≤ 4000, texto plano o HTML simple como el de Folio, con funciones, privacidad y "requiere una cuenta gratuita"), `changelogs/1.txt` (≤ 500).
6. Verifica que las anclas coincidan con los encabezados reales (GitHub: minúsculas, espacios → `-`, quita `&` y signos).

## Criterios de aceptación

- [ ] `git diff --stat release/v1.0.0` solo muestra archivos permitidos.
- [ ] `wc -m fastlane/metadata/android/*/short_description.txt` ≤ 80; `full_description.txt` ≤ 4000; `changelogs/1.txt` ≤ 500.
- [ ] Ningún dato inventado: cada función, permiso y número sale de este brief o del código.
- [ ] `grep -n "TODO\|lorem\|example.com\|capsule-render\|Ingresá\|tenés" README*.md CONTRIBUTING.md CHANGELOG.md` sin resultados.
- [ ] La huella SHA-256 aparece idéntica en `README.md` y `README.es.md`.
- [ ] `{{TAMANO}}` aparece tal cual (el jefe lo reemplaza): no inventes el tamaño.
