# Instalar Slay como app nativa en Linux Mint (Cinnamon / X11)

> Guía de cómo convertir el build de Flutter en una app nativa del sistema:
> con icono en menú + barra de tareas, sin pantalla gris y sin depender del
> proyecto. Todo esto se probó paso a paso el 15-oct-2026.

---

## TL;DR (los 3 bugs y sus causas)

| Síntoma | Causa raíz | Solución |
|---|---|---|
| **Ventana toda gris** (motor sin dibujar) | Build sin las claves de Supabase: `flutter build linux` NO lee el `.env`; el runner de dev sí lo hace vía `run.sh --dart-define`. Al fallar la init, el motor queda sin renderizar | Compilar con `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` |
| **Barra de tareas gris / sin icono** | El runner de Flutter Linux no setea `_NET_WM_ICON`, y sin `StartupWMClass` Cinnamon no empeja la ventana con el `.desktop` | (a) setear el icono en `my_application.cc` con `gtk_window_set_icon_from_file` y (b) declarar `StartupWMClass=com.y0ner.slay_flutter.Com.y0ner.slay_flutter` en el `.desktop` |
| **Icono del menú gris** | `~/.local/share/icons/hicolor/` sin `index.theme` (la caché falla) o caché desactualizada; además GTK falla silenciosamente al resolver | Usar `Icon=` con **ruta absoluta** al PNG en el `.desktop` (nunca depende de cachés) |

---

## 1) Compilar el bundle nativo (con claves)

Desde la raíz del proyecto (`~/Desktop/Projects/slay-flutter`):

```bash
# Cargar las claves del .env (mismo mecanismo que run.sh)
set -a; source .env; set +a

flutter build linux --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
```

⚠️ **Sin los `--dart-define` la app compila pero abre en gris.** El error es
silencioso: la ventana abre con el tamaño correcto, pero el motor no pinta
nada. Si es tu caso, no culpes al build: compila de nuevo con las claves.

Refs: `run.sh` (cripto fuente de vérité de cómo se compila), `.env` (gitignored).

## 2) Meter el icono en el bundle

`flutter build` NO copia el icono al bundle (no está declarado como asset en
pubspec, y no es un asset: es el icono del ejecutable). Cópialo a mano:

```bash
cp assets/icon/icon_1024.png build/linux/x64/release/bundle/icon.png
```

Esto es requisito del parche del paso 4: el runner busca `icon.png`
**junto al binario** (`/proc/self/exe` → dirname → `icon.png`).

> Si rehaces el build a mano, este `cp` SIEMPRE va después. Está documentado
> también como comentario en `linux/runner/my_application.cc`.

## 3) Instalar como app nativa

```bash
BUNDLE=build/linux/x64/release/bundle
mkdir -p ~/.local/opt
rm -rf ~/.local/opt/slay_flutter
cp -r "$BUNDLE" ~/.local/opt/slay_flutter
chmod +x ~/.local/opt/slay_flutter/slay_flutter

# Icono absoluto (para el .desktop, sin cachés)
mkdir -p ~/.local/share/icons
cp assets/icon/icon_1024.png ~/.local/share/icons/slay_flutter.png

# Lanzador
mkdir -p ~/.local/share/applications
cat > ~/.local/share/applications/slay-flutter.desktop <<'EOF'
[Desktop Entry]
Name=Slay (tareas)
GenericName=Gestor de tareas
Comment=Slay — gestor de tareas multiplataforma sobre Supabase
Exec=/home/<tu-usuario>/.local/opt/slay_flutter/slay_flutter
Icon=/home/<tu-usuario>/.local/share/icons/slay_flutter.png
Terminal=false
Type=Application
Categories=Office;ProjectManagement;
StartupNotify=true
StartupWMClass=com.y0ner.slay_flutter.Com.y0ner.slay_flutter
Keywords=tareas;tasks;slay;todo;
EOF

desktop-file-validate ~/.local/share/applications/slay-flutter.desktop
update-desktop-database ~/.local/share/applications
```

### Por qué cada línea rara del `.desktop`

- **`Icon=` con ruta absoluta** (`/home/<tu-usuario>/.local/share/icons/slay_flutter.png`):
  NO uso `Icon=slay_flutter` porque el `hicolor` local del usuario no tiene
  `index.theme`, así que `gtk-update-icon-cache` falla ("No theme index file")
  y GTK resuelve el icono como inexistente → **gris**. Ruta absoluta = cero cachés.
- **`StartupWMClass`**: es el class que Flutter le pone a la ventana en X11
  (`com.y0ner.slay_flutter.Com.y0ner.slay_flutter`). Sin esa línea Cinnamon no
  asocia la ventana corriendo con el entry del menú → **barra de tareas gris**.
  Si cambia el `application_id` (pubspec o CMake), el `WM_CLASS` cambia y hay
  que actualizarlo; se consulta en vivo con:
  ```bash
  xprop -id <win_id> WM_CLASS   # con la app abierta
  # ó
  wmctrl -lx | grep slay
  ```

## 4) Ícono de la ventana (parté del proyecto, ya aplicado)

`linux/runner/my_application.cc` — dentro de `my_application_activate`,
**sobre la instancia ya creada** (el `set_default_icon_*` NO funciona aquí
porque la ventana ya existe):

```cpp
// tras gtk_window_set_default_size(), ANTES de gtk_widget_show(window)
g_autofree gchar* exe = g_file_read_link("/proc/self/exe", nullptr);
if (exe) {
  g_autofree gchar* exe_dir = g_path_get_dirname(exe);
  g_autofree gchar* icon_path =
      g_build_filename(exe_dir, "icon.png", nullptr);
  gtk_window_set_icon_from_file(window, icon_path, nullptr);
}
```

Verificación de que compiló bien (en vez de confiar):

```bash
O=build/linux/x64/release/runner/CMakeFiles/slay_flutter.dir/my_application.cc.o
[ "$(stat -c %Y "$O")" -ge "$(stat -c %Y linux/runner/my_application.cc)" ] \
  && echo "runner recompilado"
```

## 5) Probar que funciona (sin abrir a mano)

```bash
# Lanzar vía entry (como Cinnamon) y verificar ventana + icono de ventana
gtk-launch slay-flutter &
sleep 6
wmctrl -lx | grep -i slay          # debe listar la ventana
xprop -id $(wmctrl -lx | awk 'tolower($0)~/slay/{print $1;exit}') _NET_WM_ICON
# debe empezar "_NET_WM_ICON(...)" y no "_NET_WM_ICON:  not found."
```

## 6) Actualizar la app instalada (cada vez que cambies código)

```bash
cp .env.example .env 2>/dev/null    # si es la primera vez
set -a; source .env; set +a        # claves al entorno
flutter build linux --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
cp assets/icon/icon_1024.png build/linux/x64/release/bundle/icon.png
rm -rf ~/.local/opt/slay_flutter
cp -r build/linux/x64/release/bundle ~/.local/opt/slay_flutter
chmod +x ~/.local/opt/slay_flutter/slay_flutter
```

> Tip: nunca mates el binario con `pkill -f '...'`: en un shell interactivo el
> `pkill -f` coincide con LA PROPIA LÍNEA del comando (el `-f` busca en el
> cmdline completo del bash que lo ejecuta) y te matas a ti mismo. Usa:
> ```bash
> ps -eo pid,cmd | awk '/local\/opt\/slay_flutter/ && !/awk/{print $1}' | xargs -r kill
> ```

## 7) Verificación rápida de todo

```bash
# binario ejecutable + icono en bundle
[ -x ~/.local/opt/slay_flutter/slay_flutter ] && [ -f ~/.local/opt/slay_flutter/icon.png ] && echo "bundle OK"
# desktop válido con WM class
desktop-file-validate ~/.local/share/applications/slay-flutter.desktop && echo "entry OK"
# la app corre
pgrep -f '^/home/<tu-usuario>/.local/opt/slay_flutter/slay_flutter' && echo "app viva"
```

---

## Checklist de restauración (si formateo el sistema)

1. `sudo apt install -y clang cmake ninja-build pkg-config libgtk-3-dev` (deps del runner Flutter Linux)
2. Clonar el repo y seguir pasos 1 → 3 de esta guía
3. Abrir desde el menú "Slay (tareas)" — el Quick Look con Espacio (Nemo) para
   `.md` es otro módulo (`mint-restoration/markdown-previewer`)
4. Verificación visual: icono naranja en barra de tareas y menú; documento de
   tareas visible en pantalla (no gris)

## Notas historicas (por qué de cada decisión)

- El "gris" NO es un bug de Flutter ni de Impeller: es solo la app sin
  `--dart-define`. Se descartó la vGPU/Impeller con `xprop` del renderizado
  (Impeller logeó bien con "Using the Impeller rendering backend").
- `flutter build linux` ignora `.env` porque el runner de dev pasa los
  `--dart-define` y el de build no hereda nada del `run.sh`.
- El `.desktop` del proyecto (`github-md-editor.desktop` otro caso) NO es el
  mismo: cada app (Slay vs editor MD) lleva su entry, su icono y su WM class.
- `~/.local/opt/` en vez de `/usr/local/opt/` para no necesitar sudo.

---
*Documento creado por Buffy (Freebuff) el 15-oct-2026, tras convertir la app a
nativa y depurar los 3 bugs de esta guía en vivo.*
