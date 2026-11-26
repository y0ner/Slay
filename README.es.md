<div align="center">
  <img src="fastlane/metadata/android/en-US/images/icon.png" alt="Ícono de Slay" width="120" />
  <h2>Slay</h2>
  <h4>Tu día, tu foco y tu dinero en un solo lugar</h4>

  <p>
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">
      <img src="https://img.shields.io/badge/Descargar-APK-1A1A1A?style=for-the-badge&logo=android&logoColor=white" alt="Descargar APK" />
    </a>
  </p>

  <p>
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">
      <img src="https://img.shields.io/github/v/release/y0ner/slay-flutter?label=Versi%C3%B3n&color=3B6CF6" alt="Última versión" />
    </a>
    <a href="LICENSE">
      <img src="https://img.shields.io/badge/Licencia-GPLv3-3E63DD" alt="Licencia: GPLv3" />
    </a>
    <img src="https://img.shields.io/badge/Android-7.0%2B-30A46C" alt="Android 7.0+" />
    <img src="https://img.shields.io/badge/Flutter-3.47-02569B" alt="Hecho con Flutter 3.47" />
    <img src="https://img.shields.io/badge/Supabase-Auth%20%7C%20Postgres%20%7C%20Realtime-3ECF8E?logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Rastreo-Ninguno-1A1A1A" alt="Sin rastreo" />
  </p>

  <p>
    <a href="README.md">English</a> &middot; Español
  </p>

  <p>
    <a href="#capturas">Capturas</a> &bull;
    <a href="#funciones">Funciones</a> &bull;
    <a href="#descarga-e-instalación">Descarga</a> &bull;
    <a href="#privacidad">Privacidad</a> &bull;
    <a href="#compilar-desde-el-código">Compilar</a> &bull;
    <a href="#contribuir">Contribuir</a> &bull;
    <a href="#licencia">Licencia</a>
  </p>

  <p>
    <a href="https://slay-tareas.vercel.app">Sitio web</a> &bull;
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">Lanzamientos</a> &bull;
    <a href="CHANGELOG.md">Historial de cambios</a>
  </p>

  <p>Versión actual: <strong>1.0.0</strong> &mdash; <a href="CHANGELOG.md">notas de la versión</a></p>
</div>

---

## Capturas

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/featureGraphic.png" alt="Gráfico destacado de Slay" width="820" />
</p>

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/1.png" alt="Pantalla Mi Día en tema claro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" alt="Vista general de categorías en tema claro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" alt="Tareas de una categoría en tema claro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/4.png" alt="Temporizador Pomodoro de foco en tema claro" width="200" />
  <br/>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/5.png" alt="Vista de calendario en tema claro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/6.png" alt="Transacciones de finanzas en tema oscuro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/7.png" alt="Estadísticas de finanzas en tema oscuro" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/8.png" alt="Pantalla Mi Día en tema oscuro" width="200" />
</p>

## Descripción

Slay reúne tu día, tu foco y tus finanzas personales en un solo lugar. Desarrollada con Flutter, respaldada por Supabase y diseñada con persistencia local mediante SQLite (Drift), Slay ofrece un entorno unificado para Android, Linux y Windows que te ayuda a dominar tu día sin comprometer tu privacidad.

## Funciones

### Tareas y categorías

- **Mi Día**: Vista inteligente para las tareas cuya fecha o recordatorio caen hoy. Incluye contador de pendientes en tiempo real, reordenamiento por arrastre, deslizar hacia abajo para refrescar, deslizar a la derecha para completar y a la izquierda para editar.
- **Gestión de categorías**: 8 paletas de colores personalizables con reordenamiento, creación, edición y eliminación de categorías.
- **Subtareas y acciones en lote**: Creación, marcado y borrado de subtareas por elemento. Vista de tareas completadas para reactivarlas o eliminarlas de forma definitiva, además de borrado en lote de tareas tachadas dentro de una categoría.
- **Tarjetas enriquecidas**: Muestran el número de orden correlativo, avance de subtareas, insignias de fecha/recordatorio y tiempo acumulado de foco. Permiten copiar el título al portapapeles con un toque y cuentan con acceso directo para «Enviar a Foco».

### Foco (Pomodoro)

- **Asistente de configuración de 3 pasos**: Ajuste de minutos totales (con atajos rápidos de 5, 15 y 30 min), cantidad de intervalos (1 a 12) y duración de descansos (0 a 30 min), con cálculo del tiempo real total de la sesión.
- **Transición automática de fases**: Alternancia automática entre trabajo y descanso, con controles para pausar, reanudar, saltar descansos o detener la sesión.
- **Precisión basada en reloj real**: El temporizador mide el tiempo real transcurrido y sobrevive al segundo plano, al reposo del sistema y al cierre forzado de la app.
- **Finalización de sesión**: Al terminar el tiempo, permite marcar la tarea asociada como completada, solicitar minutos adicionales de foco o reiniciar la sesión.
- **Historial local**: Registro detallado de sesiones agrupado por tarea, conservado exclusivamente en el dispositivo.
- **Notificación persistente**: Servicio en primer plano en Android que muestra el estado activo y la cuenta regresiva en vivo.

### Calendario y recordatorios

- **Vistas flexibles**: Visualización por mes, 2 semanas y semana, con botón de acceso rápido a «Hoy», indicadores gráficos en los días con tareas y listado de actividades del día seleccionado.
- **Alarmas exactas en Android**: Programación de alarmas exactas con respaldo inexacto, reprogramadas automáticamente al reiniciar el teléfono (`RECEIVE_BOOT_COMPLETED`).
- **Sincronización con calendario del teléfono**: Integración opcional con el calendario nativo del dispositivo. Crea eventos con alertas a la hora exacta y 10 minutos antes, y los elimina automáticamente al completar la tarea.

### Finanzas (tema oscuro)

- **Libro contable completo**: Registro de ingresos, gastos y transferencias entre cuentas (con posibilidad de registrar comisión de transferencia). Diseñado exclusivamente en tema oscuro para máxima legibilidad.
- **Estructura multicuentas**: Cuentas de Efectivo, Banco y Tarjeta de crédito con saldo inicial personalizable (admite saldo negativo para pasivos y deudas), opción de ocultar y reordenamiento.
- **Categorías personalizadas**: Categorías de ingresos y gastos con selector de iconos emoji, edición y orden personalizado.
- **Teclado numérico y calculadora**: Teclado numérico integrado en pantalla con separador de miles y calculadora completa (+, −, ×, ÷ con precedencia de operaciones), compatible con teclado físico en escritorio.
- **Vistas temporales**: Navegación de transacciones en vistas Diario, Calendario y Mensual, acompañadas de un banner superior con el resumen de Ingresos, Gastos y Balance neto.
- **Búsqueda y filtros**: Búsqueda por texto, filtrado combinado por cuenta, categoría y rango de fechas, junto con modo de selección múltiple para borrado en lote.
- **Estadísticas visuales**: Gráfico de torta con distribución de gastos por categoría para la semana, mes, año o rango personalizado, y estadísticas globales con gráfico de saldo de 6 meses y barras comparativas de ingresos frente a gastos.
- **Moneda**: Peso colombiano (COP).

### Sincronización y modo sin conexión

- **Autenticación segura**: Inicio de sesión y registro con correo electrónico y contraseña gestionados por Supabase Auth.
- **Carga instantánea sin conexión**: Las tareas y categorías cargan al instante desde la base de datos local SQLite mediante Drift y se actualizan en tiempo real vía WebSockets.
- **Cola sin conexión confiable**: Cualquier cambio en tareas, categorías o transacciones realizado sin internet se almacena en la tabla local `pending_ops` y se sube automáticamente en cuanto se restablece la conectividad.
- **Indicador animado de estado**: Pastilla visual que refleja en todo momento la salud de la conexión («Sin internet · N pendientes», «Sincronizando…», «Sincronizado»).

### Ajustes y escritorio

- **Temas**: Soporte para tema Claro, Oscuro o del Sistema en el gestor de tareas (el módulo de Finanzas se mantiene en tema oscuro por diseño).
- **Cierre de sesión seguro**: Al cerrar sesión se eliminan los datos locales de finanzas del dispositivo.
- **Adaptaciones para escritorio**: Interfaz responsiva con distribución equitativa del ancho en barras de navegación, lista compacta de categorías en Linux, ventana inicial de 1280×720 y atajos de teclado físico para el módulo financiero.

## Limitaciones conocidas

- Los recordatorios de tareas solo emiten sonidos y notificaciones en Android (no se emiten notificaciones de escritorio en Linux ni en Windows).
- Las subtareas y el reordenamiento de tareas requieren actualmente una conexión activa a internet.
- El módulo de Finanzas opera exclusivamente en pesos colombianos (COP) y no cuenta con sincronización en tiempo real por WebSockets (los datos se actualizan al entrar a la pantalla, al reconectar la red o al pulsar «Sincronizar ahora»).
- La interfaz de usuario está disponible únicamente en español; los selectores de fecha del sistema se muestran según el idioma del sistema operativo (inglés).
- Es necesario crear una cuenta gratuita (correo y contraseña) para utilizar la aplicación.

## Descarga e instalación

- **Última APK**: Descarga [`slay-v1.0.0-arm64.apk`](https://github.com/y0ner/slay-flutter/releases/latest) desde [GitHub Releases](https://github.com/y0ner/slay-flutter/releases/latest).
- **Descarga directa desde la web**: Disponible en la página web oficial en [https://slay-tareas.vercel.app/slay-v1.0.0-arm64.apk](https://slay-tareas.vercel.app/slay-v1.0.0-arm64.apk).
- **Tamaño del paquete**: {{TAMANO}} (arm64).
- **Requisitos**: Android 7.0 o superior (`minSdk 24`, `targetSdk 36`).
- **Escritorio**: Las versiones para Linux y Windows pueden compilarse y ejecutarse desde el código fuente (`./run.sh linux`, `./run.sh install-linux`, `flutter run -d windows`).

### Instalar en Android

1. Descarga el archivo `slay-v1.0.0-arm64.apk` en tu dispositivo Android.
2. Abre el archivo descargado. Si el sistema lo solicita, autoriza la instalación de aplicaciones de orígenes desconocidos para tu navegador o gestor de archivos.
3. Abre Slay, crea tu cuenta gratuita o inicia sesión, y comienza a organizar tus tareas y finanzas.

### Certificado de firma de la APK

Las versiones oficiales de lanzamiento están firmadas con una clave release exclusiva del proyecto. Puedes verificar la autenticidad e integridad del paquete APK descargado utilizando la herramienta `apksigner` del SDK de Android:

```bash
apksigner verify --print-certs slay-v1.0.0-arm64.apk
```

Datos esperados del certificado:
- **Certificado**: `CN=Slay, OU=y0ner, C=CO`
- **Huella digital SHA-256**:
```
57:DD:98:D3:9A:88:70:EF:23:6D:36:E8:62:23:A7:F0:0E:8C:C5:60:C8:5D:39:84:CC:E6:86:89:29:29:61:6D
```

## Permisos

| Permiso | Propósito |
| :--- | :--- |
| `INTERNET` | Conexión con el servidor Supabase para autenticación, sincronización de base de datos y eventos en tiempo real. |
| `ACCESS_NETWORK_STATE` | Detección del estado de la conexión para alternar entre el almacenamiento en cola local y la sincronización en la nube. |
| `POST_NOTIFICATIONS` | Envío de alertas de recordatorios de tareas y notificación en vivo del temporizador Pomodoro en Android 13+. |
| `SCHEDULE_EXACT_ALARM` | Programación de alarmas del sistema a la hora exacta configurada por el usuario. |
| `USE_EXACT_ALARM` | Garantizar la ejecución de alarmas exactas en Android 14+ (`targetSdk 34+`). |
| `RECEIVE_BOOT_COMPLETED` | Reprogramar de forma automática los recordatorios pendientes tras reiniciar el teléfono. |
| `READ_CALENDAR` | Consultar los calendarios del dispositivo cuando el usuario activa voluntariamente la sincronización. |
| `WRITE_CALENDAR` | Crear y eliminar eventos en el calendario del teléfono correspondientes a las tareas programadas. |
| `FOREGROUND_SERVICE` | Mantener el temporizador de Foco en ejecución en segundo plano junto con su notificación activa. |
| `FOREGROUND_SERVICE_SPECIAL_USE` | Declarar el uso especializado de servicios en primer plano en conformidad con Android 14+. |
| `WAKE_LOCK` | Activar brevemente el procesador para garantizar la entrega puntual de alarmas y notificaciones. |
| `VIBRATE` | Hacer vibrar el dispositivo al dispararse recordatorios de tareas o alertas del temporizador. |

## Privacidad

- **Sin analítica ni rastreo**: Sin Firebase, Sentry, Crashlytics, Google Analytics ni AdMob. La aplicación no incluye bibliotecas de telemetría ni publicidad.
- **Almacenamiento protegido en la nube**: La única conexión remota que se establece es con tu proyecto Supabase. La información de tu cuenta, tareas, categorías, subtareas y finanzas está protegida mediante políticas Row Level Security (RLS) en PostgreSQL, garantizando que cada usuario únicamente pueda leer y escribir sus propios registros.
- **Datos locales prioritarios**: El historial de sesiones de foco, el estado del temporizador, los ajustes de tema, la configuración de sincronización con el calendario y la cola de modificaciones pendientes en SQLite se conservan únicamente en tu dispositivo.
- **Privacidad del calendario**: Los eventos de tareas solo se escriben en los calendarios locales de tu teléfono si activas manualmente la sincronización en la pantalla de ajustes.

## Compilar desde el código

### Requisitos previos

- [SDK de Flutter](https://docs.flutter.dev/get-started/install/linux) 3.47.1 (Dart ^3.8).
- SDK de Android con herramientas de plataforma (`minSdk 24`, `targetSdk 36`) o paquetes de compilación en Linux:
  ```bash
  sudo apt install clang cmake ninja-build libgtk-3-dev
  ```

### Instrucciones de compilación

1. Clona el repositorio e instala las dependencias:
   ```bash
   git clone https://github.com/y0ner/slay-flutter.git
   cd slay-flutter
   flutter pub get
   ```

2. Genera los archivos de código (esquema Drift, modelos Freezed y serialización JSON):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

3. Configura el backend en Supabase:
   - Crea un proyecto en [supabase.com](https://supabase.com).
   - En el **SQL Editor**, ejecuta los siguientes archivos de migración en orden estricto:
     - `supabase/migrations/001_init.sql` (tablas iniciales, funciones y disparadores)
     - `supabase/migrations/002_rls.sql` (políticas de seguridad Row Level Security)
     - `supabase/migrations/004_auto_user_id.sql` (disparador para asignación automática de `user_id`)
     - `supabase/migrations/006_realtime_publication.sql` (publicación para eventos en tiempo real)
     - `supabase/migrations/007_finance_module.sql` (esquema de finanzas, tipos enum, disparadores y RLS)
     *(Nota: `003` y `005` son scripts exclusivos para la migración histórica de datos desde Google Sheets).*
   - Copia la plantilla `.env.example` a `.env` y configura tus claves:
     ```bash
     cp .env.example .env
     ```
     Completa los valores de `SUPABASE_URL` y `SUPABASE_ANON_KEY`.

4. Ejecuta la aplicación:
   - **Linux desktop**:
     ```bash
     ./run.sh linux
     ```
   - **Instalar en Linux Mint / Ubuntu** (`~/.local/opt` y lanzador de escritorio):
     ```bash
     ./run.sh install-linux
     ```
   - **Android (dispositivo conectado)**:
     ```bash
     ./run.sh android
     ```
   - **Compilar APK Release**:
     ```bash
     ./run.sh apk
     ```
   - **Windows**:
     ```bash
     flutter run -d windows
     ```
   - **Ejecutar pruebas y análisis estático**:
     ```bash
     ./run.sh test
     ./run.sh analyze
     ```

### Configuración de firma release

Para firmar compilaciones release con tu propio almacén de claves, crea el archivo `android/key.properties` (ignorado por git):

```properties
storeFile=/ruta/a/tu_keystore.jks
storePassword=tu_contrasena_keystore
keyAlias=tu_alias_de_clave
keyPassword=tu_contrasena_de_clave
```

Si no defines `android/key.properties`, la compilación release se firmará con la clave de depuración predeterminada.

### Resolución de problemas

| Síntoma | Causa / Solución |
| :--- | :--- |
| `SocketException: Failed host lookup` | Verifica la variable `SUPABASE_URL` en `.env` (asegúrate de no dejar el marcador `xxxxx.supabase.co`). |
| Pastilla roja permanente de estado | El dispositivo se encuentra sin conexión. Las modificaciones están guardadas en SQLite y se subirán al reconectar. |
| `JdkImageTransform` / `core-for-system-modules.jar` | Incompatibilidad de Android Gradle Plugin < 8.2.1 con JDK 21. Configura AGP 8.2.1 o superior en `android/settings.gradle`. |
| `requires core library desugaring to be enabled` | Asegúrate de incluir `coreLibraryDesugaringEnabled true` y `desugar_jdk_libs:2.0.4` en `android/app/build.gradle`. |
| `BUILD FAILED` en Android por licencias del SDK | Ejecuta en la terminal `flutter doctor --android-licenses` y acepta los términos de las licencias. |
| Las notificaciones no suenan ni se muestran | En Android 13+, ingresa a Ajustes del sistema &rarr; Aplicaciones &rarr; Slay &rarr; Notificaciones y concede el permiso correspondiente. |

## Tecnologías y arquitectura

### Stack

- **Framework**: Flutter 3.47.1 (Dart ^3.8)
- **Gestión de estado**: Riverpod 2.6.1 (`flutter_riverpod`, `riverpod_annotation`)
- **Enrutamiento**: `go_router` 14.8.1 con protección de sesión (auth guards)
- **Base de datos y backend**: `supabase_flutter` 2.15.4 (Auth, PostgreSQL, Row Level Security, Realtime)
- **Persistencia local y cola sin conexión**: Drift 2.35.3 (`drift_flutter`, SQLite)
- **Gráficos y visualización**: `fl_chart` 0.69.2
- **Componentes de calendario**: `table_calendar` 3.1.3
- **Notificaciones y tareas en segundo plano**: `flutter_local_notifications` 17.2.4, `device_calendar` 4.3.3, `flutter_foreground_task` 8.17.0
- **Sistema y conectividad**: `connectivity_plus` 6.1.5, `shared_preferences` 2.5.3, `wakelock_plus` 1.2.8
- **Tipografía**: Fuentes Geist Mono y Geist Pixel (SIL Open Font License)

### Resumen de arquitectura

```
slay-flutter/
├── lib/
│   ├── main.dart, app.dart            # Punto de entrada, inicialización del router y configuración del tema
│   ├── core/                          # Enrutador con guard de sesión, config de Supabase, tokens de tema terminal
│   ├── data/                          # Modelos, repositorios, base de datos Drift (app_database.dart), cola de sincronización
│   ├── features/                      # Módulos: my_day, tasks, pomodoro, calendar, finance, settings
│   │   └── finance/                   # Finanzas organizadas en capas diferenciadas: data / domain / presentation
│   ├── notifications/                 # Notificaciones locales, gestor de alarmas exactas, servicio de calendario
│   └── widgets/                       # Componentes compartidos (tarjetas de tareas, categorías, pastilla de red)
├── supabase/migrations/               # Migraciones SQL de PostgreSQL, disparadores y reglas Row Level Security
├── bin/migrate.dart                   # Script de migración única desde archivos CSV de Google Sheets
└── run.sh                             # Script integral para desarrollo, pruebas y compilación
```

## Cómo se construyó

Slay sustituye dos aplicaciones previas creadas por el autor (una app Android en Kotlin con Jetpack Compose y una versión de escritorio en Compose Multiplatform) mediante un único código base en Flutter.

El proyecto fue desarrollado con agentes de inteligencia artificial bajo el liderazgo técnico y la revisión minuciosa del autor:
- El **módulo de Finanzas** fue programado por un agente DeepSeek a lo largo de 7 capas incrementales (ramas `feature/finance-capa-0` a `feature/finance-capa-6`) siguiendo una especificación técnica formal (`docs/desarrollo/guia-finanzas.md`).
- La **preparación de esta versión v1.0.0** fue coordinada por un agente jefe (Claude Code) delegando tareas a agentes trabajadores (Gemini CLI `agy`), cada uno en su propio worktree de git con estricta revisión de código, análisis estático y pruebas automatizadas antes de la integración en `dev`.

Cada funcionalidad y corrección fue probada en un teléfono físico con Android real y en entorno de escritorio Linux antes de publicarse.

## Contribuir

¡Agradecemos las contribuciones de la comunidad! Consulta el documento [`CONTRIBUTING.md`](CONTRIBUTING.md) para conocer las pautas de ramas, estilo de código, mensajes de commit y flujo de Pull Requests.

Los agentes de inteligencia artificial que colaboren en el proyecto deben seguir estrictamente las directivas de [`AGENTS.md`](AGENTS.md).

## Componentes de terceros

- **Tipografía**: Geist Mono y Geist Pixel, bajo licencia [SIL Open Font License (OFL)](http://scripts.sil.org/OFL).
- **Librerías**: Todos los paquetes de Flutter utilizados son de código abierto y se rigen por sus respectivas licencias permisivas (MIT, BSD-3-Clause, Apache 2.0).

## Licencia

Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0** (GPLv3).

```
Slay — Cross-platform task manager, focus timer, and personal finances.
Copyright (C) 2026 Yoner (https://github.com/y0ner)

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.
```
