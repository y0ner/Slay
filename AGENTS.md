# Manual operativo para agentes de IA — Slay

Slay es un gestor de tareas, foco (Pomodoro) y finanzas personales en Flutter
(Android, Linux y Windows) respaldado por Supabase, con modo offline (Drift).
Rige cómo trabajan los agentes de IA en este repositorio. Si algo de este
archivo choca con una instrucción de un brief, gana este archivo.

## 1. Roles

| Rol | Quién | Qué hace |
|---|---|---|
| **Humano** | Yoner | Aprueba cada oleada, autoriza los merges y prueba en su celular Android y en Linux. |
| **Agente jefe** | Claude Code | Escribe los briefs, crea ramas y *worktrees*, revisa, corre pruebas y builds, abre los PR y fusiona a `dev` con autorización. |
| **Agentes trabajadores** | Gemini (CLI `agy`) | Implementan **una tarea por rama**, en su propio *worktree*, tocando solo los archivos de su brief. |

## 2. Flujo (una tarea = una rama = un PR)

1. El jefe crea el *worktree*: `git worktree add ../worktrees/slay-<rama> -b <rama> <base>`.
2. El trabajador recibe `docs/agentes/briefs/<id>.md` y trabaja **solo** en su *worktree*.
3. El trabajador hace commits pequeños y **no hace push**.
4. El jefe revisa (sección 4), hace push y abre el PR contra `dev` (o la rama base del brief).
5. Si algo falla, el jefe devuelve el error exacto; el trabajador corrige en la misma rama.
6. `main` solo recibe cambios tras la prueba del humano en el celular.

## 3. Reglas para los trabajadores

1. **Aislamiento:** solo los "Archivos permitidos" del brief. Si hace falta otro, se detiene y lo reporta.
2. **Sin merge, push, rebase ni cambio de rama.**
3. **Solo análisis estático:** puede correr `flutter analyze --no-pub`; **no** `flutter test`, `flutter build` ni `flutter pub get` (los corre el jefe, uno a la vez).
4. **Sin dependencias nuevas** (el *sandbox* no tiene red): se piden al jefe.
5. **Código completo:** sin `TODO`/`FIXME`, métodos vacíos, datos falsos ni errores silenciados.
6. **Pruebas:** toda lógica nueva en `lib/data/` o `lib/features/*/data|domain` llega con su prueba en `test/`.
7. **Diseño:** usar los tokens de `lib/core/theme/tokens/` y `TerminalTheme`; nada de colores ni tamaños sueltos.
8. **Idioma:** español en comentarios, textos de usuario y commits. Los documentos públicos en inglés (`README.md`, textos `en-US`) son la excepción que indique el brief.
9. **Commits:** imperativo, sin emoji y **sin firma de autor** (ni `Co-Authored-By` de ninguna IA).

### Alcance prohibido

- Nunca versionar `.env`, `android/key.properties`, claves `.jks` ni la `service_role` de Supabase.
- No tocar `supabase/migrations/` ni las políticas RLS sin un brief dedicado.
- No inventar funciones, cifras ni capturas en la documentación: todo sale del código o del brief.

## 4. Lista de revisión de cada PR (jefe)

1. **[Aislamiento]** Solo cambió los archivos permitidos.
2. **[Integridad]** Sin `TODO`, simulaciones en producción ni errores silenciados.
3. **[Análisis]** `flutter analyze --no-pub` sin problemas.
4. **[Pruebas]** `flutter test` en verde (local; el CI de la cuenta puede no arrancar por facturación).
5. **[Criterios]** Cada criterio de aceptación del brief se puede señalar en el diff.
6. **[Entorno real]** El PR dice qué deben probar los humanos.
