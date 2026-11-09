#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# Slay · Script de desarrollo y ejecución
# Ejecuta la app con las claves de Supabase leídas de .env
#
# Uso:
#   ./run.sh                  (Ejecuta en Linux desktop o detecta Android)
#   ./run.sh linux            (Ejecuta en Linux desktop)
#   ./run.sh android          (Ejecuta en dispositivo Android conectado)
#   ./run.sh windows          (Ejecuta en Windows si aplica)
#   ./run.sh build-apk        (Compila el APK release para celular con Supabase)
#   ./run.sh test             (Ejecuta pruebas unitarias)
#   ./run.sh analyze          (Ejecuta análisis estático con linter)
# ─────────────────────────────────────────────────────────────
set -euo pipefail

# Priorizar JDK 17 si está instalado o el JBR de Android Studio
if [ -d "/usr/lib/jvm/java-17-openjdk-amd64" ]; then
  export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
elif [ -d "/usr/lib/jvm/java-21-openjdk-amd64" ]; then
  export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
else
  export JAVA_HOME="${JAVA_HOME:-/home/yoner/.local/share/flatpak/app/com.google.AndroidStudio/current/active/files/extra/jbr}"
fi

export ANDROID_HOME="${ANDROID_HOME:-/home/yoner/Android/Sdk}"
export PATH="$JAVA_HOME/bin:$HOME/flutter/bin:$ANDROID_HOME/platform-tools:$PATH"

ACTION="${1:-linux}"

# 1. Opción para análisis estático
if [ "$ACTION" = "analyze" ]; then
  echo "▶ Ejecutando análisis estático..."
  flutter analyze --no-pub "${@:2}"
  exit 0
fi

# 2. Opción para ejecutar tests
if [ "$ACTION" = "test" ]; then
  echo "▶ Ejecutando pruebas unitarias..."
  flutter test "${@:2}"
  exit 0
fi

if [ ! -f .env ]; then
  echo "❌ No se encontró .env"
  echo "   cp .env.example .env  y completá los valores"
  exit 1
fi

# shellcheck disable=SC1091
set -a
source .env
set +a

if [ -z "${SUPABASE_URL:-}" ] || [ -z "${SUPABASE_ANON_KEY:-}" ]; then
  echo "❌ .env debe definir SUPABASE_URL y SUPABASE_ANON_KEY"
  exit 1
fi

# 3. Opción para compilar el APK directamente
if [ "$ACTION" = "build-apk" ] || [ "$ACTION" = "apk" ]; then
  echo "▶ Compilando APK Release de Slay..."
  flutter build apk --release \
    --android-skip-build-dependency-validation \
    --dart-define=SUPABASE_URL="$SUPABASE_URL" \
    --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
    "${@:2}"
  echo "✔ APK generado con éxito en: build/app/outputs/flutter-apk/app-release.apk"
  ls -lh build/app/outputs/flutter-apk/app-release.apk 2>/dev/null || true
  exit 0
fi

DEVICE="$ACTION"

# Si se especificó 'android', detectar automáticamente el ID del dispositivo conectado
if [ "$DEVICE" = "android" ]; then
  ANDROID_ID=""
  if command -v adb >/dev/null 2>&1; then
    ANDROID_ID=$(adb devices | awk '$2=="device"{print $1}' | head -n 1 || true)
  fi
  if [ -z "$ANDROID_ID" ] && command -v flutter >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    ANDROID_ID=$(flutter devices --machine 2>/dev/null | python3 -c "import sys, json; devs = json.load(sys.stdin); androids = [d['id'] for d in devs if 'android' in d.get('targetPlatform', '')]; print(androids[0] if androids else '')" 2>/dev/null || true)
  fi

  if [ -n "$ANDROID_ID" ]; then
    echo "📱 Dispositivo Android detectado: $ANDROID_ID"
    DEVICE="$ANDROID_ID"
  else
    echo "⚠️  No se detectó ningún dispositivo Android conectado vía adb/flutter."
  fi
fi

echo "▶ Ejecutando Slay en $DEVICE"
echo "  URL: $SUPABASE_URL"

flutter run -d "$DEVICE" \
  --android-skip-build-dependency-validation \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  "${@:2}"
