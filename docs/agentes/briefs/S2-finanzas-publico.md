# Brief S2 · Finanzas lista para usuarios públicos (semillas genéricas y textos)

- **Rama:** `fix/finanzas-publico` · **Worktree:** `~/Desktop/Projects/worktrees/slay-fix-finanzas-publico` · **Base:** `release/v1.0.0`
- **Lee primero:** `AGENTS.md` (reglas obligatorias).
- **Objetivo:** que un usuario nuevo que descargue la APK pública reciba categorías y cuentas de Finanzas genéricas en español (sin datos personales del autor), y que el módulo no muestre controles ni textos falsos.

## Contexto (por qué)

La APK v1.0.0 será pública y cualquiera podrá crear una cuenta. Hoy:

1. `lib/features/finance/data/finance_seed_categories.dart` siembra a **cada usuario nuevo** 10 categorías de ingreso (ids `a1000000-0000-4000-8000-0000000000NN`, NN = 01…10) y 15 de gasto (ids `b2000000-0000-4000-8000-0000000000NN`, NN = 01…15) con nombres personales del autor ("Familia", "Familia", "Contacto", "Beca 🎓", "Temu Devolución", "Ahorro", "Trabajos extra 💲", "Reparación Moto 🏍️", "familia 👪", "Organización del cuarto 🛏️"…) y "Other" en inglés.
2. `lib/features/finance/data/repositories/finance_account_repository.dart` (`ensureSeeded`, ~línea 44-90) siembra las cuentas "Cash", "Accounts" y "Card" (ids `c3000000-0000-4000-8000-00000000000N`, N = 1…3), en inglés.
3. `lib/features/finance/presentation/screens/category_manager_screen.dart` muestra un interruptor "Subcategorías" (`_buildSubcategoriesToggle`, `_subcategoriesEnabled`, ~línea 29 y 136-158) que no hace nada.
4. `lib/features/finance/presentation/screens/finance_section_overview_screen.dart` (~línea 580) dice "Datos: Guardados en este dispositivo", pero Finanzas se sincroniza con Supabase (`lib/features/finance/data/sync/finance_sync_service.dart`).

**Restricción crítica (la cuenta del autor ya tiene estas filas en Supabase):** las semillas usan ids fijos y una fecha `DateTime.utc(2000)` para que, al sincronizar, **gane la versión remota**. Por eso:
- **Reutiliza exactamente los mismos ids** y **no agregues ids nuevos**: la nueva lista de ingresos usa un subconjunto de `a1000000-…-000000000001`…`…010` y la de gastos un subconjunto de `b2000000-…-000000000001`…`…015`; las cuentas conservan `c3000000-…-000000000001`…`…003`.
- No cambies la fecha de siembra, la lógica de `ensureSeeded`, el `insertAllOnConflictUpdate` ni nada de `sync/`. Solo cambian nombres, íconos (emoji), colores (de `financeCategoryPalette`) y la cantidad de elementos.

## Archivos permitidos

- `lib/features/finance/data/finance_seed_categories.dart`
- `lib/features/finance/data/repositories/finance_account_repository.dart` (solo los nombres de las tres cuentas sembradas y su comentario)
- `lib/features/finance/presentation/finance_providers.dart` (solo el comentario que menciona "Cash/Accounts/Card", ~línea 80)
- `lib/features/finance/presentation/screens/category_manager_screen.dart`
- `lib/features/finance/presentation/screens/finance_section_overview_screen.dart` (solo el texto de "Datos")
- `test/finance_*_test.dart` y `test/desktop_adaptations_test.dart`: **solo** para actualizar los nombres sembrados que las pruebas esperan ("Cash" → "Efectivo", etc.). No debilites ni borres aserciones.
- `test/finance_seed_categories_test.dart` (**nuevo**)

## Qué hacer

1. Reemplaza `financeSeedCategories` por categorías genéricas en español, útiles para cualquier persona en Colombia (la moneda es COP), con un emoji en `icon` y el emoji al final del `name` como ya hace el archivo (p. ej. `'Comida 🍔'` con `icon: '🍔'`):
   - **Ingresos (6, ids …001 a …006):** Salario 💼, Ventas 🛒, Freelance 💻, Regalos 🎁, Reembolsos ↩️, Otros ingresos 💵.
   - **Gastos (12, ids …001 a …012):** Comida 🍔, Transporte 🚌, Hogar 🏠, Servicios 💡, Salud 💊, Educación 📚, Ropa 👕, Entretenimiento 🎮, Cuidado personal 💈, Mascotas 🐾, Regalos 🎁, Otros gastos 📦.
   - `sortOrder` 0…n-1 y colores de `financeCategoryPalette` en rotación. Quita los comentarios "(Screenshot 14)" que ya no aplican.
2. Cuentas sembradas: "Cash" → **"Efectivo"**, "Accounts" → **"Banco"**, "Card" → **"Tarjeta"** (mismos ids, tipos y orden). Ajusta el comentario de `ensureSeeded` y el de `finance_providers.dart`.
3. Quita el interruptor "Subcategorías" y su estado `_subcategoriesEnabled` de `category_manager_screen.dart` (sin dejar código muerto).
4. Cambia el valor de "Datos" a **"Sincronizados con tu cuenta"**.
5. Actualiza las pruebas que esperaban los nombres viejos y crea `test/finance_seed_categories_test.dart` que compruebe:
   - que todos los ids de `financeSeedCategories` pertenecen a los rangos antiguos (`a1000000-0000-4000-8000-0000000000NN` con NN ≤ 10 para ingresos; `b2000000-0000-4000-8000-0000000000NN` con NN ≤ 15 para gastos) y no se repiten;
   - que ningún nombre contiene las palabras del autor: `Familia`, `familia`, `Familia`, `Contacto`, `Beca`, `Temu`, `Trabajos extra`, `Moto`, `Opl`, `Other`.

## Criterios de aceptación

- [ ] `grep -rniE "familia|familia|familia|contacto|beca|temu|trabajos extra|reparaci|opl y|ahorro" lib/` no devuelve nada.
- [ ] `grep -rn "'Cash'\|'Accounts'\|'Card'\|'Other'\|Subcategorías\|_subcategoriesEnabled\|Guardados en este dispositivo" lib/` no devuelve nada.
- [ ] Ningún id nuevo: los ids de semillas son un subconjunto de los anteriores (lo prueba `test/finance_seed_categories_test.dart`).
- [ ] `git diff --stat release/v1.0.0` solo muestra archivos permitidos.
- [ ] `flutter analyze --no-pub` sin problemas.

## Qué se probará en el entorno real (lo hace el humano)

- Con una cuenta **nueva**: Finanzas muestra las cuentas Efectivo / Banco / Tarjeta y las categorías nuevas; el gestor de categorías ya no tiene "Subcategorías".
- Con la cuenta **del autor** tras reinstalar: sus categorías y cuentas siguen con sus nombres de siempre (gana Supabase).
