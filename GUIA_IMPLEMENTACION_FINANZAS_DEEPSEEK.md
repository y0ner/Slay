# 📘 ESPECIFICACIÓN TÉCNICA Y GUÍA DE IMPLEMENTACIÓN: MÓDULO DE FINANZAS PERSONALES PARA SLAY FLUTTER
**Destinatario:** DeepSeek V4.1 Flash fast 10  
**Rol de DeepSeek:** Desarrollador Junior Flutter  
**Rol del Usuario (Yoner):** Tech Lead / Revisor de PRs / Aprobador Visual  
**Estado de la aplicación base (Slay):** 100% Funcional en Producción. Cero tolerancia a regresiones.  
**Ubicación del Proyecto:** `/home/yoner/Desktop/Projects/slay-flutter`

---

## 🛑 1. CONTRATO DE TRABAJO Y DIRECTIVAS OBLIGATORIAS (LEER ANTES DE TOCAR CÓDIGO)

DeepSeek, estás recibiendo una asignación de ingeniería crítica. La aplicación existente `Slay` es un gestor de tareas y pomodoro completamente funcional con persistencia local (Drift/SQLite), sincronización con Supabase y arquitectura Riverpod.

Debes seguir estas **REGLAS INQUEBRANTABLES**:

1. **NO HACER TODO DE GOLPE:** Está estrictamente prohibido intentar implementar todo el módulo en una sola pasada o en un solo commit. Trabajarás **exclusivamente por Capas (Layers)**.
2. **POLÍTICA DE RAMAS (GIT BRANCHING OBLIGATORIO):**
   - Para **CADA CAPA**, deberás crear una rama específica derivada de la rama base:
     `git checkout -b feature/finance-capa-X-<nombre-capa>`
   - Nunca hagas commit directo en `main` ni en ramas de trabajo existentes.
   - Cada commit debe tener mensajes atómicos y descriptivos (`feat(finance): ...`, `fix(finance): ...`).
3. **PUNTO DE CONTROL Y APROBACIÓN VISUAL POR YONER (PR REVIEW):**
   - Al finalizar cada capa, ejecutarás `flutter analyze` y verificarás que no haya errores de compilación ni de tipado.
   - Presentarás un **Reporte de Entrega de Capa** en tu respuesta y te **DETENDRÁS**.
   - **NO tienes autorización** para comenzar la Capa N+1 hasta que Yoner revise tu código, ejecute la app, valide la UI en su dispositivo y te responda explícitamente:  
     `"APROBADO: Puedes avanzar a la Capa X"`.
4. **INTEGRIDAD DE SLAY (CERO REGRESIONES):**
   - El código existente de tareas (`lib/features/tasks`), "Mi Día" (`lib/features/my_day`), Pomodoro (`lib/features/pomodoro`), Calendario de tareas (`lib/features/calendar`) y Ajustes (`lib/features/settings`) **NO DEBE SER MODIFICADO** a menos que sea estrictamente el punto de enlace de navegación en `home_shell.dart` y `app_router.dart`.
   - Las pruebas unitarias existentes de Slay deben seguir pasando al 100%.
5. **CERO PLACEHOLDERS / CERO CÓDIGO FLOJO:**
   - Prohibido dejar `// TODO: implementar más tarde`.
   - Prohibido dejar pantallas vacías con `Center(child: Text("Próximamente"))`.
   - Prohibido inventar atajos en las fórmulas financieras o en el diseño de las pantallas.
6. **MONEDA EXCLUSIVA (PESO COLOMBIANO - COP):**
   - **SOLO** se maneja Peso Colombiano (COP). Prohibido añadir selector o conversor multimoneda innecesario.
   - En el teclado personalizado el indicador de moneda será fijo (`COP` o `$`).
   - Todos los montos deben formatearse con el estándar de las capturas: `$ #,##0.00` (ej: `$ 1,845,000.00`, `$ 30,000.00`, `$ 925,000.00`).
   - Crear una utilidad centralizada `FinanceFormatters.formatMoney(double amount)` usando el paquete `intl` para garantizar consistencia en todas las vistas.

---

## 🧭 2. ARQUITECTURA DE INTEGRACIÓN Y CONCEPTO DE "TRANSFORMACIÓN"

### 2.1 El Flujo de "Transformación" a Modo Finanzas
La app original Slay tiene un diseño de "terminal cálida" (papel cálido `#FDF6EF`, marrón oscuro `#17110D`, acento naranja quemado).
La aplicación de finanzas que vamos a clonar posee un diseño moderno y oscuro (estilo *Money Manager / Registro Contable*): fondo carbón `#1B1C20`, paneles `#26292E`, azul eléctrico `#3B82F6` para ingresos y rojo coral `#FA5252` para gastos.

**¿Cómo conviven ambos mundos sin destruirse?**
1. **Punto de Entrada:** En el `HomeShell` de Slay (`lib/features/home/home_shell.dart`), en la barra inferior de navegación se añade una nueva opción: **Finanzas** (con ícono `Icons.account_balance_wallet_outlined` / `Icons.account_balance_wallet`).
2. **Transformación Inmersiva:** Al pulsar "Finanzas", la navegación entra a la ruta `/finance`. En este momento se monta el **`FinanceShell`** (`lib/features/finance/presentation/finance_shell.dart`):
   - Se oculta la barra inferior de Slay.
   - Se aplica un sub-tema visual propio (`FinanceTheme`) con paleta oscura carbón, rojo coral y azul eléctrico.
   - Se despliega la propia barra de navegación de Finanzas con 4 pestañas:
     - `Trans.` (Transacciones)
     - `Estad.` (Estadísticas y Gráficas)
     - `Cuentas` (Gestión de Cuentas y Saldos)
     - `Más` (Opciones, Categorías, Configuración y Salida)
3. **Botón de Retorno a Slay ("Volver a Tareas"):**
   - En el encabezado superior de `FinanceShell` (o en la barra de acciones) existirá un botón visible y rotulado:  
     `[ <- Volver a Slay ]` o ícono de salida que ejecuta `context.go('/')`.
   - Al salir, la aplicación vuelve de inmediato a su estado original de Slay (Mi Día / Tareas) con su tema de terminal intacto.

---

## 🎨 3. SISTEMA DE DISEÑO DE FINANZAS (DESIGN TOKENS)

Crea el archivo `lib/features/finance/theme/finance_theme.dart` con estas constantes exactas:

```dart
import 'package:flutter/material.dart';

class FinanceColors {
  // Fondos y Superficies
  static const Color background = Color(0xFF1B1C20);      // Fondo principal scaffold
  static const Color card = Color(0xFF26292E);            // Tarjetas y paneles
  static const Color cardSubtle = Color(0xFF212328);      // Paneles secundarios
  static const Color divider = Color(0xFF34383F);         // Líneas divisorias sutiles
  
  // Tipografía
  static const Color textPrimary = Color(0xFFFFFFFF);     // Texto blanco principal
  static const Color textSecondary = Color(0xFF8E929B);   // Texto gris secundario
  static const Color textMuted = Color(0xFF5D616A);       // Texto atenuado / timestamps
  
  // Colores Financieros Semánticos
  static const Color income = Color(0xFF3B82F6);          // Azul eléctrico (+ Ingresos / Capital)
  static const Color expense = Color(0xFFFA5252);         // Rojo coral (- Gastos / Balance negativo)
  static const Color balanceNeutral = Color(0xFFF3F4F6);  // Blanco/Gris claro para balance neutro/positivo
  
  // Botones y Acentos
  static const Color buttonPrimary = Color(0xFFFA5252);   // Botón principal de guardado en Gasto
  static const Color buttonIncome = Color(0xFF3B82F6);    // Botón principal en Ingreso
  static const Color buttonSecondary = Color(0xFF383C44); // Botón gris continuar / teclado
  static const Color fab = Color(0xFFFA5252);             // FAB circular rojo coral
  
  // Paleta de Gráficas y Badges de Categoría (extraída de screenshots)
  static const Color chartCoral = Color(0xFFFA5252);      // #1 Mayor gasto
  static const Color chartOrange = Color(0xFFFB923C);     // #2
  static const Color chartYellow = Color(0xFFFACC15);     // #3
  static const Color chartBrightYellow = Color(0xFFEAB308);// #4
  static const Color chartLime = Color(0xFF84CC16);       // #5
  static const Color chartTeal = Color(0xFF14B8A6);       // #6
  static const Color chartPurple = Color(0xFFA855F7);     // #7
  static const Color chartCyan = Color(0xFF06B6D4);       // #8
}
```

---

## 📸 4. ESPECIFICACIÓN DETALLADA PANTALLA POR PANTALLA (ANÁLISIS DE LAS 16 FOTOS)

DeepSeek, dado que no tienes capacidad de inspección visual de alta resolución, a continuación tienes la transcripción geométrica y funcional exacta de cada una de las pantallas fotografiadas de la APK original.

---

### 🖥️ PANTALLA 1: Transacciones — Pestaña "Diario" (Screenshots 0 y 1)

#### Estructura Visual (Wireframe ASCII):
```text
┌────────────────────────────────────────────────────────┐
│ <  jul 2026  >                      ⭐   🔍   ⚙️(filtros)│ <- Header superior
├────────────────────────────────────────────────────────┤
│ [ Diario ]   Calendario   Mensual   Total   Nota       │ <- Sub-tabs deslizables
│ ────────── (línea roja coral)                          │
├────────────────────────────────────────────────────────┤
│     Ingresos              Gastos            Balance    │ <- Resumen mensual
│  1,845,000.00          925,000.00         920,000.00   │
│   (azul #3B82F6)      (rojo #FA5252)     (rojo/blanco) │
├────────────────────────────────────────────────────────┤
│ 16 [jue] 07.2026          $ 45,000.00    $ 150,000.00  │ <- Header de Día
│                                                        │
│  Ventas              Venta de camiseta     $ 45,000.00 │ <- Item (Ingreso)
│  Accounts                                              │
│                                                        │
│  Cuidado Pers...     Accounts              $ 30,000.00 │ <- Item (Gasto)
│  Ropa                Accounts             $ 120,000.00 │ <- Item (Gasto)
├────────────────────────────────────────────────────────┤
│ 15 [mié] 07.2026       $ 1,800,000.00    $ 775,000.00  │ <- Header de Día
│                                                        │
│  Comida              Accounts              $ 18,000.00 │
│  Transporte          Accounts              $ 12,000.00 │
│  Servicios           Accounts              $ 95,000.00 │
│  Salario             Accounts           $ 1,800,000.00 │ (Ingreso)
│  Hogar               Accounts             $ 650,000.00 │
│                                                        │
│                                              ┌─────┐   │
│                                              │  +  │   │ <- FAB circular #FA5252
│                                              └─────┘   │
├────────────────────────────────────────────────────────┤
│  [📋 Trans.]     [📊 Estad.]    [💰 Cuentas]    [··· Más]│ <- Bottom Bar Finanzas
└────────────────────────────────────────────────────────┘
```

#### Especificación de Elementos:
1. **Header Superior:**
   - Selector de fecha con flechas: `<  jul 2026  >`. Al tocar el texto central se despliega un selector de mes/año (modal).
   - Acciones a la derecha:
     - `⭐` Favoritos / Acceso rápido.
     - `🔍` Búsqueda de transacciones por texto de nota o descripción.
     - `⚙️` Filtro por cuentas, categorías o rango de montos.
2. **Sub-pestañas:**
   - `Diario`, `Calendario`, `Mensual`, `Total`, `Nota`. Barra de desplazamiento horizontal con subrayado en color acento rojo coral.
3. **Caja de Resumen (Banner):**
   - Fondo `#212328`, padding vertical 12px.
   - Tres columnas equitativas:
     - **Ingresos:** etiqueta en gris, monto en azul eléctrico `1,845,000.00`.
     - **Gastos:** etiqueta en gris, monto en rojo coral `925,000.00`.
     - **Balance:** etiqueta en gris, monto en blanco (`920,000.00`) o rojo si es negativo.
4. **Lista Agrupada por Día:**
   - **Header de Grupo (Día):**
     - Izquierda: Número de día en grande y negrita (`16`), chip redondeado con el día de semana (`jue`), y formato fecha `07.2026` en gris atenuado.
     - Derecha: Subtotal ingresos del día (azul) y subtotal gastos del día (rojo).
   - **Fila de Transacción:**
     - Columna izquierda: Nombre de categoría (`Ropa 👕`, `Servicios 💡`, `Salario 💼`). Debajo o al lado: Nota corta (`Venta de camiseta`) y nombre de la cuenta (`Accounts`, `Cash`, etc.) en gris tenue.
     - Columna derecha: Monto formateado con signo `$ 120,000.00` coloreado según el tipo (azul para ingresos, rojo para gastos).
     - Al tocar un item: abre el formulario en modo edición.
     - Al deslizar (dismissible): opción de eliminar.
5. **FAB:**
   - Botón circular flotante rojo coral (`#FA5252`) con ícono `+` blanco. Abre el formulario de nueva transacción.

---

### 🖥️ PANTALLA 2: Transacciones — Pestaña "Calendario" (Screenshot 1)

#### Estructura Visual:
- Misma cabecera `< jul 2026 >` y mismo banner de resumen (Ingresos, Gastos, Balance).
- **Matriz de Calendario Mensual (Grid 7 columnas):**
  - Encabezados de días: `dom` (rojo), `lun`, `mar`, `mié`, `jue`, `vie`, `sáb` (azul).
  - Cada celda representa un día del mes con bordes de 0.5px color `#34383F`.
  - Si un día tiene movimientos financieros, la celda muestra 3 líneas compactas apiladas verticalmente:
    - Línea 1 (Azul): Monto de ingresos del día (ej: `1,800,000.00`).
    - Línea 2 (Rojo): Monto de gastos del día (ej: `775,000.00`).
    - Línea 3 (Gris/Blanco): Balance neto del día (ej: `1,025,000.00`).
  - Al pulsar sobre un día con transacciones, la parte inferior de la pantalla o un bottom-sheet despliega el desglose de transacciones de ese día seleccionado.

---

### 🖥️ PANTALLA 3: Transacciones — Pestaña "Mensual" (Screenshot 2)

#### Estructura Visual:
- Cabecera anual: `< 2026 >` con acciones (estrella, lupa, filtro).
- Banner anual de resumen con Ingresos totales del año, Gastos anuales y Balance neto acumulado.
- **Lista Acordeón por Meses (orden descendente):**
  - Filas principales por mes: `nov`, `oct`, `sept`, `ago`, `jul`, `jun`, `may`.
  - Cada fila mensual muestra a la derecha:
    - Ingresos en azul: `$ 1,845,000.00`
    - Gastos en rojo: `$ 925,000.00`
    - Balance debajo en gris/rojo: `$ 920,000.00`
  - **Desglose Semanal Expandible:** Al tocar el mes `jul`, se expande una lista con las semanas del mes:
    - `26.07 ~ 01.08`: $ 0.00 / $ 0.00
    - `19.07 ~ 25.07`: $ 0.00 / $ 0.00
    - `12.07 ~ 18.07`: $ 1,845,000.00 / $ 925,000.00 / $ 920,000.00
    - `05.07 ~ 11.07`: $ 0.00 / $ 0.00
    - `28.06 ~ 04.07`: $ 0.00 / $ 0.00

---

### 🖥️ PANTALLA 4: Pestaña "Estad." (Estadísticas y Gráfica Circular) (Screenshots 3, 4, 5)

#### Estructura Visual:
1. **Barra Superior:**
   - `< jul 2026 >` con flechas para cambiar de período.
   - Selector desplegable de período a la derecha: `[ Mensual ⌄ ]`. Al tocar abre el menú (Screenshot 5):
     - `Semanal`
     - `Mensual`
     - `Anual`
     - `Según un período` (selector de rango de fechas personalizado).
2. **Selector de Modo (Segmented Tabs):**
   - Pestaña izquierda: `Ingresos $ 1,845,000.00` (subrayado azul al activarse).
   - Pestaña derecha: `Gastos $ 925,000.00` (subrayado rojo coral al activarse).
3. **Gráfica de Pastel (Pie Chart - Screenshots 3 y 4):**
   - Renderizada con el paquete `fl_chart`.
   - Slices proporcionadas con los colores semánticos (`chartCoral`, `chartOrange`, `chartYellow`, `chartBrightYellow`, `chartLime`).
   - Líneas de llamada (callout lines) que apuntan desde la rebanada hacia la etiqueta externa con el nombre de categoría y el porcentaje (ej: `Salario 💼 97.6%`, `Ventas 🛒 2.4%`, o en gastos: `Hogar 🏠 70.3%`, `Ropa 👕 13.0%`, `Servicios 💡 10.3%`).
4. **Lista de Categorías Ordenada por Mayor Gasto/Ingreso:**
   - Debajo de la gráfica circular se lista cada categoría ordenada descendentemente:
     - **Badge de porcentaje:** Rectángulo redondeado con color de fondo correspondiente a la rebanada de la gráfica y texto blanco/oscuro con el porcentaje (ej: `[ 70% ]`, `[ 13% ]`, `[ 10% ]`, `[ 3% ]`).
     - **Nombre de la categoría:** Texto blanco (`Hogar 🏠`, `Ropa 👕`, `Servicios 💡`, `Cuidado personal 💈`, `Comida 🍔`).
     - **Monto total:** Formateado a la derecha (`$ 650,000.00`, `$ 120,000.00`).

---

### 🖥️ PANTALLA 5: Pestaña "Cuentas" (Gestión de Patrimonio y Carteras) (Screenshots 6 y 7)

#### Estructura Visual:
1. **Header Superior:**
   - Título: `Cuentas`.
   - Ícono de gráfica de barras `📊` (`Estadísticas totales`).
   - Ícono de 3 puntos verticales `⋮`. Al tocarlo despliega el menú (Screenshot 7):
     - `Añadir` (Crear nueva cuenta: Efectivo, Banco, Tarjeta).
     - `Mostrar/Ocultar` (Ocultar cuentas inactivas o con balance 0).
     - `Eliminar` (Eliminar cuenta).
     - `Modificar órdenes` (Reordenamiento visual mediante drag & drop).
2. **Caja de Resumen de Patrimonio:**
   - `Capital`: `$ 1,350,000.00` (Azul eléctrico)
   - `A deber`: `$ 0.00` (Rojo coral)
   - `Balance`: `$ 1,350,000.00` (Blanco / Neutro)
3. **Lista de Cuentas Agrupadas por Tipo:**
   - **Grupo Cash (Efectivo):**
     - Fila: `Cash` - Saldo `$ 0.00`.
   - **Grupo Accounts (Cuentas bancarias / Débito):**
     - Fila: `Accounts` - Saldo `$ 1,350,000.00` (Azul).
   - **Grupo Card (Tarjetas de crédito):**
     - Fila: `Card` - Subtítulos: `Saldo a pagar $ 0.00` | `Saldo restante $ 0.00`.

---

### 🖥️ PANTALLA 6: Pantalla "Estadísticas Totales" (Screenshot 8)

Accedida pulsando el ícono `📊` de la pantalla de Cuentas.
1. **Cabecera:** `<- Estadísticas totales`, selector de fecha `< nov 2026 >`.
2. **Indicador Superior:** `Saldo 1,350,000.00`.
3. **Gráfica 1 (Superior - Histórico de Saldo en Línea):**
   - Eje Y con marcas: `0`, `750k`, `1,500k`.
   - Eje X con los últimos 6 meses: `jun`, `jul`, `ago`, `sept`, `oct`, `nov`.
   - Línea roja coral continua conectando puntos circulares rellenos en cada mes mostrando la evolución del patrimonio.
   - Debajo de cada mes, etiqueta con el saldo numérico (ej: `jun: 430,000.00`, `jul: 1,350,000.00`).
4. **Gráfica 2 (Inferior - Comparativa Ingresos vs Gastos en Barras Dobles):**
   - Eje Y con escala monetaria (`0`, `500k`, `1 000k`, `1 500k`, `2 000k`).
   - Eje X con los 6 meses.
   - Por cada mes, dos barras verticales paralelas:
     - Barra Azul: Total de Ingresos del mes.
     - Barra Roja/Marrón: Total de Gastos del mes.
   - En la base se muestran los valores exactos de cada barra (Azul: `1,845,000.00`, Rojo: `925,000.00`).

---

### 🖥️ PANTALLA 7: Formulario de Nueva / Edición de Transacción (Screenshots 9, 10, 11, 12, 13, 14, 15)

Esta pantalla es el corazón operativo del módulo de finanzas.

#### Componentes del Formulario:
```text
┌────────────────────────────────────────────────────────┐
│ <-  Gasto / Ingreso / Transferencia                ⭐   │
├────────────────────────────────────────────────────────┤
│   [  Ingreso  ]      [  Gasto  ]     [ Transferencia ] │ <- Type Selector
├────────────────────────────────────────────────────────┤
│ Fecha        3/11/2026 (mar)  2:32 p.m.   🔁 Repetir   │ <- Selector fecha/hora
│ Importe      ___________________________  [Comisión]   │ <- Input monto (+ cursor)
│ Categoría    ___________________________               │ <- Abre BottomSheet
│ Cuenta       ___________________________     ⇅ (swap)  │ <- Abre selector cuenta
│ Nota         ___________________________               │ <- Input texto corto
├────────────────────────────────────────────────────────┤
│ + Etiqueta                                             │ <- Chips de tags
│ Descripción                             📷 (foto)      │ <- Input multilínea
├────────────────────────────────────────────────────────┤
│ ┌───────────────────────────┐ ┌──────────────────────┐ │
│ │          Guardar          │ │      Continuar       │ │ <- Botones de acción
│ └───────────────────────────┘ └──────────────────────┘ │
├────────────────────────────────────────────────────────┤
│  Dinero                                     🌐      ✖  │ <- Header Teclado
│  ┌──────┬──────┬──────┬──────┐                         │
│  │  1   │  2   │  3   │  ⌫   │                         │
│  ├──────┼──────┼──────┼──────┤                         │
│  │  4   │  5   │  6   │  -   │                         │ <- Teclado Numérico
│  ├──────┼──────┼──────┼──────┤                         │    Integrado (Custom)
│  │  7   │  8   │  9   │  🧮  │                         │
│  ├──────┼──────┼──────┼──────┤                         │
│  │      │  0   │  .   │Final.│                         │
│  └──────┴──────┴──────┴──────┘                         │
└────────────────────────────────────────────────────────┘
```

#### Especificación de Dinámica por Modo:
1. **Modo GASTO (Screenshots 9 y 10):**
   - Pill "Gasto" activo con fondo oscuro y borde rojo coral `#FA5252`.
   - Botón `[ Guardar ]` en color rojo coral `#FA5252`.
   - Botón `Finalizar` del teclado numérico en color rojo coral `#FA5252`.
   - Campos: Fecha, Importe, Categoría, Cuenta, Nota, Etiqueta, Descripción.
2. **Modo INGRESO (Screenshot 11):**
   - Pill "Ingreso" activo con borde azul eléctrico `#3B82F6`.
   - Botón `[ Guardar ]` en color azul eléctrico `#3B82F6`.
   - Línea de foco de `Importe` en azul eléctrico.
   - Campos: Fecha, Importe, Categoría (de ingresos), Cuenta destino, Nota, Etiqueta, Descripción.
3. **Modo TRANSFERENCIA (Screenshot 12):**
   - Pill "Transferencia" activo con borde blanco/gris.
   - Botón `[ Comisión ]` al lado de Importe para imputar costos de transacción bancaria.
   - Campo `De` (Cuenta origen).
   - Botón `↓↑` (Swap) para intercambiar cuenta origen y destino con una sola pulsación.
   - Campo `A` (Cuenta destino).
   - Campos de Nota, Etiqueta y Descripción.
4. **Acción de los Botones Inferiores:**
   - `[ Guardar ]`: Valida, inserta la transacción en la base de datos, actualiza saldos de cuentas y cierra la pantalla volviendo a la lista.
   - `[ Continuar ]`: Valida, guarda la transacción inmediatamente y limpia el campo de importe y nota, manteniendo la fecha y cuenta seleccionada para permitir ingresar múltiples gastos seguidos sin salir.
5. **Teclado Numérico Integrado (Custom Numeric Keypad - Screenshot 10):**
   - No se utiliza el teclado virtual del sistema para el importe; se utiliza este teclado integrado para máxima velocidad.
   - Barra superior del teclado: texto de moneda ("Dinero"), ícono de globo `🌐` para cambiar divisa, y botón `✕` para ocultar el teclado.
   - Rejilla 4x4:
     - Fila 1: `1`, `2`, `3`, `⌫` (Backspace con borrado rápido sostenido).
     - Fila 2: `4`, `5`, `6`, `-` (Resta).
     - Fila 3: `7`, `8`, `9`, `🧮` (Calculadora aritmética: permite operaciones como `20000 + 15000` y calcula el resultado).
     - Fila 4: espacio/vacío, `0`, `.`, `Finalizar` (cierra teclado y valida monto).
6. **Selector de Fecha (Screenshot 13):**
   - Diálogo DatePicker con tema oscuro, cabecera grande con el día seleccionado (`Mar, 3 de nov`), y selector circular en color verde azulado/teal `#14B8A6`.
7. **Bottom Sheet de Selección de Categorías (Screenshots 14 y 15):**
   - Se despliega desde abajo al tocar el campo `Categoría`.
   - Cabecera: Título "Categoría", ícono de lápiz (para editar/añadir categorías) y `✕` para cerrar.
   - Rejilla de 3 columnas de botones con texto y emoji:
     - **Categorías de Ingreso (Screenshot 14):**
       `Other`, `Opl y juegos 🎮`, `Beca 🎓`, `Familia`, `Familia`, `Contacto`, `Temu Devolución`, `Ahorro`, `Trabajos extra 💲`, `Familia 💲`.
     - **Categorías de Gasto (Screenshot 15):**
       `Other`, `Colectivo 🚗`, `Hogar 🏠`, `Organización del cuarto 🛏️`, `Gasolina ⛽`, `Cuidado Personal / Imagen 👤`, `Reparación Moto 🏍️`, `Comida Rápida y Antojos 🍟 🍦`, `familia 👪`, `Desayuno 🍳`, `Almuerzo 🍛`, `Cena 🍝`, `Utiles ✏️`, `Peluquería 💈`, `Comida Saludable 🍎`.

---

## 🗄️ 5. MODELO DE DATOS Y PERSISTENCIA (DRIFT + SUPABASE)

Debes estructurar el esquema en SQLite (Drift) y Supabase para sincronización bidireccional y funcionamiento 100% offline.

### 5.1 Tablas Drift (en `lib/data/local/finance_tables.dart` o agregadas a `AppDatabase`)

```dart
// 1. Cuentas Financieras
class FinanceAccountsTable extends Table {
  TextColumn get id => text()();                          // UUID v4
  TextColumn get name => text()();                        // Ej: "Cash", "Bancolombia", "Visa"
  TextColumn get type => text()();                        // 'cash', 'account', 'card'
  RealColumn get initialBalance => real().withDefault(const Constant(0.0))();
  RealColumn get currentBalance => real().withDefault(const Constant(0.0))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 2. Categorías Financieras
class FinanceCategoriesTable extends Table {
  TextColumn get id => text()();                          // UUID v4
  TextColumn get name => text()();                        // Ej: "Transporte 🚌"
  TextColumn get type => text()();                        // 'income' o 'expense'
  TextColumn get icon => text().nullable()();             // Emoji o identificador de ícono
  TextColumn get color => text().nullable()();            // Hex string del color
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 3. Transacciones
class FinanceTransactionsTable extends Table {
  TextColumn get id => text()();                          // UUID v4
  TextColumn get type => text()();                        // 'income', 'expense', 'transfer'
  RealColumn get amount => real()();                      // Monto numérico
  RealColumn get fee => real().withDefault(const Constant(0.0))(); // Comisión en transferencias
  TextColumn get categoryId => text().nullable()();       // Relación a FinanceCategories
  TextColumn get accountId => text()();                   // Cuenta origen o principal
  TextColumn get toAccountId => text().nullable()();      // Cuenta destino (para transferencias)
  DateTimeColumn get date => dateTime()();                // Fecha y hora del movimiento
  TextColumn get note => text().nullable()();             // Concepto corto (ej: "Venta de camiseta")
  TextColumn get description => text().nullable()();      // Descripción detallada
  TextColumn get tag => text().nullable()();              // Etiqueta
  TextColumn get imagePath => text().nullable()();        // Ruta de comprobante/foto
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
```

### 5.2 Migración SQL Supabase (`supabase/migrations/007_finance_module.sql`)
Crea el script de migración SQL con Row Level Security (RLS) basado en `auth.uid()` para cuando se active la sincronización remota:
- Tablas: `finance_accounts`, `finance_categories`, `finance_transactions`.
- Triggers para actualización automática del campo `updated_at`.
- Políticas de RLS: `select`, `insert`, `update`, `delete` filtrando por `user_id = auth.uid()`.

---

## 🏗️ 6. PLAN DE TRABAJO ESTRATIFICADO POR CAPAS (PASO A PASO)

DeepSeek, debes ejecutar **ESTRICTAMENTE** una capa a la vez, crear su rama, programarla, probarla, y esperar la aprobación de Yoner antes de pasar a la siguiente.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        MAPA DE RUTA POR CAPAS                          │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 0: Fundaciones de Datos, Repositorios y Modelos                  │
│          Rama: feature/finance-capa-0-db-models                        │
│          -> Modelos Freezed, Tablas Drift, Repositorios Riverpod       │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 1: Navegación, Shell y Transformación Visual                     │
│          Rama: feature/finance-capa-1-shell-theme                      │
│          -> Tab "Finanzas" en Slay, FinanceShell, Botón Salir a Slay   │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 2: Formulario de Transacción y Teclado Numérico                  │
│          Rama: feature/finance-capa-2-transaction-form                 │
│          -> Custom Keypad 4x4, Selector Ingreso/Gasto/Transferencia,   │
│             Bottom-sheet de Categorías, DatePicker, Guardar/Continuar  │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 3: Vistas de Transacciones (Diario, Calendario y Mensual)        │
│          Rama: feature/finance-capa-3-transactions-views               │
│          -> Vista Diario agrupada por día, Calendario matricial con    │
│             ingreso/gasto/balance en celda, Acordeón mensual/semanal   │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 4: Módulo de Cuentas y Saldos                                    │
│          Rama: feature/finance-capa-4-accounts                         │
│          -> Pantalla Cuentas, Totales de Capital y Deuda, Menú 3-dots, │
│             Creación y edición de cuentas, Drag & Drop reorder         │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 5: Estadísticas y Gráficas Avanzadas                             │
│          Rama: feature/finance-capa-5-stats-charts                     │
│          -> Pie Chart con fl_chart y badges porcentuales ordenados,    │
│             Selector de período, Histórico en Línea y Barras Dobles    │
├────────────────────────────────────────────────────────────────────────┤
│  CAPA 6: Pulido, Filtros, Búsqueda y Sincronización Supabase           │
│          Rama: feature/finance-capa-6-polish-sync                      │
│          -> Búsqueda de transacciones, Filtros, Supabase Sync offline, │
│             Revisión final de PR para merge en main                    │
└────────────────────────────────────────────────────────────────────────┘
```

---

### 📦 DETALLE DE EJECUCIÓN DE CADA CAPA

#### 🔹 CAPA 0: Fundaciones de Datos, Repositorios y Modelos
- **Rama:** `feature/finance-capa-0-db-models`
- **Tareas:**
  1. Agregar dependencia `fl_chart: ^0.69.0` (o compatible con Flutter 3.47) en `pubspec.yaml` sin alterar las dependencias fijadas existentes (`wakelock_plus: 1.2.8`, `flutter_foreground_task: 8.17.0`).
  2. Crear modelos de dominio inmutables en `lib/features/finance/domain/`:
     - `finance_account.dart`
     - `finance_category.dart`
     - `finance_transaction.dart`
  3. Configurar tablas Drift en `lib/data/local/` o integrarlas en `app_database.dart` incrementando la versión del esquema limpiamente con migración.
  4. Crear `lib/features/finance/data/repositories/`:
     - `finance_account_repository.dart`
     - `finance_category_repository.dart`
     - `finance_transaction_repository.dart`
  5. Sembrar categorías iniciales por defecto (las que se muestran en los screenshots: Ingresos y Gastos) para que la app no arranque vacía.
  6. Crear utilidad `lib/features/finance/utils/finance_formatters.dart` para formateo estricto en Peso Colombiano (COP): `$ #,##0.00` con `intl`.
  7. Escribir pruebas unitarias que validen: formateo monetario COP, inserción de transacción de gasto (resta saldo de cuenta), ingreso (suma saldo de cuenta) y transferencia (resta de cuenta A y suma en cuenta B).
- **Criterio de Entrega Capa 0:**
  - `flutter analyze` 0 warnings / 0 errores.
  - Tests unitarios pasando al 100%.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 1: Navegación, Shell y Transformación Visual
- **Rama:** `feature/finance-capa-1-shell-theme`
- **Tareas:**
  1. Crear `lib/features/finance/theme/finance_theme.dart` con la paleta de colores y estilos de texto definidos en la Sección 3.
  2. Crear `lib/features/finance/presentation/finance_shell.dart`:
     - Scaffold oscuro `#1B1C20`.
     - Barra de navegación inferior propia con 4 pestañas: `Trans.`, `Estad.`, `Cuentas`, `Más`.
     - Header con botón de retorno claro `[ <- Volver a Slay ]`.
  3. En `lib/core/router/app_router.dart`:
     - Registrar la ruta `/finance` y sus subrutas (`/finance/transactions`, `/finance/stats`, `/finance/accounts`, `/finance/more`).
  4. En `lib/features/home/home_shell.dart`:
     - Añadir la opción `Finanzas` en la barra de Slay para ingresar a `/finance`.
- **Criterio de Aprobación Visual Capa 1:**
  - Yoner compila la app y presiona "Finanzas".
  - La app se transforma instantáneamente en la interfaz oscura financiera.
  - Al presionar "Volver a Slay", regresa a las tareas de Slay sin errores ni desbordamientos de renderizado.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 2: Formulario de Transacción y Teclado Numérico Integrado
- **Rama:** `feature/finance-capa-2-transaction-form`
- **Tareas:**
  1. Crear `lib/features/finance/presentation/widgets/custom_numeric_keypad.dart`:
     - Rejilla 4x4 con números `0-9`, `.`, backspace `⌫`, resta `-`, calculadora `🧮` y botón `Finalizar` coloreado según el modo (rojo coral en gasto, azul en ingreso).
     - Barra superior con moneda, globo de divisas y botón cerrar `✕`.
  2. Crear `lib/features/finance/presentation/widgets/category_picker_sheet.dart`:
     - Bottom sheet con rejilla de 3 columnas mostrando las categorías con sus emojis (Screenshots 14 y 15).
  3. Crear `lib/features/finance/presentation/screens/transaction_form_screen.dart`:
     - Selector superior segmentado: `[ Ingreso ]`, `[ Gasto ]`, `[ Transferencia ]`.
     - Campos reactivos: Fecha, Importe, Categoría, Cuenta (o De/A con swap), Nota, Etiqueta, Descripción.
     - Botón `[ Guardar ]` y botón `[ Continuar ]`.
     - Integración con el `FinanceTransactionRepository` para persistir en Drift.
- **Criterio de Aprobación Visual Capa 2:**
  - Yoner prueba abrir el formulario, teclea importes con el teclado numérico custom, selecciona categorías desde el bottom-sheet, alterna entre Ingreso/Gasto/Transferencia y verifica que se guarden transacciones de prueba.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 3: Vistas de Transacciones (Diario, Calendario y Mensual)
- **Rama:** `feature/finance-capa-3-transactions-views`
- **Tareas:**
  1. Crear `lib/features/finance/presentation/screens/transactions_screen.dart` con sub-tabs: `Diario`, `Calendario`, `Mensual`.
  2. Implementar **Vista Diario**:
     - Header con navegación de mes `< jul 2026 >`.
     - Banner de totales (Ingresos, Gastos, Balance).
     - Lista agrupada por fecha con badge de día de semana y totales por día (Screenshot 0).
     - FAB circular rojo coral que abre el formulario de nueva transacción.
  3. Implementar **Vista Calendario**:
     - Grid mensual con días dom-sáb y en cada celda los números de ingreso (azul), gasto (rojo) y balance neto (Screenshot 1).
  4. Implementar **Vista Mensual**:
     - Resumen anual `< 2026 >`.
     - Lista de meses con acordeón expandible por semanas (Screenshot 2).
- **Criterio de Aprobación Visual Capa 3:**
  - Yoner navega entre las 3 pestañas y comprueba que los datos guardados en la Capa 2 se reflejen fielmente en el Diario, Calendario y Vista Mensual tal como en las capturas.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 4: Módulo de Cuentas y Saldos
- **Rama:** `feature/finance-capa-4-accounts`
- **Tareas:**
  1. Crear `lib/features/finance/presentation/screens/accounts_screen.dart`:
     - Banner superior de Capital, A deber y Balance neto.
     - Agrupación por tipo de cuenta: `Cash`, `Accounts` (Bancos), `Card` (Tarjetas con saldo a pagar y saldo restante) (Screenshot 6).
     - Menú 3-dots: `Añadir`, `Mostrar/Ocultar`, `Eliminar`, `Modificar órdenes` (Screenshot 7).
  2. Diálogos para añadir y editar cuentas.
  3. Reordenamiento de cuentas mediante `ReorderableListView`.
- **Criterio de Aprobación Visual Capa 4:**
  - Yoner crea cuentas nuevas, transfiere dinero entre ellas, y verifica que los saldos se actualicen matemáticamente de forma correcta.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 5: Estadísticas y Gráficas Avanzadas
- **Rama:** `feature/finance-capa-5-stats-charts`
- **Tareas:**
  1. Crear `lib/features/finance/presentation/screens/stats_screen.dart`:
     - Toggle segmentado: `Ingresos $...` (azul) vs `Gastos $...` (rojo).
     - Gráfica Circular (`fl_chart.PieChart`) con porcentajes y callouts (Screenshots 3 y 4).
     - Lista clasificada de categorías con badges de color ordenados de mayor a menor porcentaje.
     - Selector desplegable de período: `Semanal`, `Mensual`, `Anual`, `Según un período` (Screenshot 5).
  2. Crear `lib/features/finance/presentation/screens/total_stats_screen.dart` (Screenshot 8):
     - Gráfica de línea de los últimos 6 meses para evolución del saldo patrimonial.
     - Gráfica de barras dobles comparativa de Ingresos vs Gastos por mes.
- **Criterio de Aprobación Visual Capa 5:**
  - Yoner valida que las gráficas sean fluidas, visualmente idénticas a las capturas y sin desbordamientos de pantalla en diferentes resoluciones.
  - Detente y espera confirmación de Yoner.

---

#### 🔹 CAPA 6: Pulido, Filtros, Búsqueda y Sincronización Supabase
- **Rama:** `feature/finance-capa-6-polish-sync`
- **Tareas:**
  1. Búsqueda de transacciones (ícono lupa `🔍`).
  2. Diálogo de filtros (ícono `⚙️`) para filtrar por cuenta, categoría o rango de fechas.
  3. Implementar sincronización bidireccional con Supabase (`FinanceSyncService`) siguiendo el mismo patrón de cola offline de `SyncService` existente en Slay.
  4. Revisión exhaustiva de código, ejecución completa de la suite de pruebas y preparación del PR final para merge en `main`.
- **Criterio de Entrega Capa 6:**
  - Módulo 100% completo, sin bugs, con soporte offline y sincronización en la nube.
  - Yoner aprueba el merge definitivo.

---

## 📋 7. PLANTILLA DEL REPORTE DE ENTREGA OBLIGATORIO PARA DEEPSEEK

Al concluir cada capa, DeepSeek DEBE responder con esta estructura formal y detenerse:

```markdown
### 📢 REPORTE DE ENTREGA DE CAPA — DEEPSEEK V4.1
**Capa Completada:** Capa [X]: [Nombre de la Capa]
**Rama Git:** `feature/finance-capa-X-...`
**Archivos Creados:**
- `lib/...`
**Archivos Modificados:**
- `lib/...`

**Verificación Técnica:**
- [x] `flutter analyze` ejecutado: 0 errores, 0 advertencias.
- [x] Pruebas unitarias de la capa: [X] tests pasados.
- [x] Integridad de Slay verificada: tareas, pomodoro y navegación original funcionan al 100%.

**Instrucciones para Revisión Visual por Yoner:**
1. Cambiar a la rama: `git checkout feature/finance-capa-X-...`
2. Ejecutar la aplicación: `flutter run`
3. Qué verificar visualmente:
   - [Paso 1...]
   - [Paso 2...]

**Estado:** DETENIDO. Esperando aprobación de Yoner para iniciar la siguiente capa.
```

---
*Fin de la Guía de Implementación Senior. Proceder con disciplina y rigor.*
