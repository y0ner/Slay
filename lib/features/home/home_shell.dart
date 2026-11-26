import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/category.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/sync/sync_service.dart';
import '../../core/theme/terminal_theme.dart';
import '../../notifications/local_notifications.dart';
import '../tasks/category_editor_dialog.dart';

/// Shell que contiene el BottomNavigationBar. El `child` que recibe
/// es la pantalla actual (gestionada por GoRouter).
///
/// Feature #10: el FAB del shell es **contextual** según la ruta:
/// - `/`             → Nueva tarea (marcada para hoy, sin reminder default)
/// - `/calendar`     → Nueva tarea (mismo diálogo, sin reminder default)
/// - `/tasks`        → Nueva categoría
/// - `/tasks/:id`    → Nueva tarea en esa categoría
/// - `/pomodoro`     → sin FAB (el picker se usa para elegir tarea)
/// - `/settings`     → sin FAB
///
/// Esto reemplaza los FABs hardcodeados en CategoryListScreen y
/// TaskListScreen — el shell es ahora la única fuente del FAB
/// principal de la app, así es consistente de tab en tab.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.child, required this.currentLocation});

  final Widget child;
  final String currentLocation;

  static const _tabs = <_TabSpec>[
    _TabSpec('/',          Icons.wb_sunny_outlined,    Icons.wb_sunny,    'Mi Día'),
    _TabSpec('/tasks',     Icons.list_alt_outlined,    Icons.list_alt,    'Tareas'),
    _TabSpec('/pomodoro',  Icons.timer_outlined,       Icons.timer,       'Pomodoro'),
    _TabSpec('/calendar',  Icons.calendar_month_outlined, Icons.calendar_month, 'Calendario'),
    _TabSpec('/finance',   Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Finanzas'),
    _TabSpec('/settings',  Icons.settings_outlined,    Icons.settings,    'Ajustes'),
  ];

  /// Iteramos en orden inverso: como `_tabs[0].path == '/'`, ese path es
  /// prefijo de TODAS las ubicaciones. Si iteráramos de menor a mayor,
  /// `'/tasks'.startsWith('/')` matchearía primero y el indicador quedaría
  /// siempre en Mi Día (índice 0) sin importar a dónde naveguemos.
  int get _currentIndex {
    for (var i = _tabs.length - 1; i >= 0; i--) {
      if (currentLocation.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fab = _fabForRoute(context);
    return Scaffold(
      // El Scaffold ya pinta el fondo (scaffoldBackgroundColor). Antes
      // había un Container con gradiente; un Container con `color:` crea
      // un ColoredBox que oculta el ink de los ListTile del body.
      body: child,
      bottomNavigationBar: _ScrollableTerminalNavBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          context.go(_tabs[i].path);
        },
        tabs: _tabs,
      ),
      floatingActionButton: fab == null
          ? null
          : FloatingActionButton(
              tooltip: fab.tooltip,
              onPressed: () {
                HapticFeedback.selectionClick();
                fab.onPressed();
              },
              child: Icon(fab.icon),
            ),
    );
  }

  /// Devuelve la spec del FAB para la ruta actual. `ctx` se pasa
  /// explícitamente porque las callbacks de los FAB necesitan un
  /// BuildContext (no tenemos uno a nivel de clase en ConsumerWidget).
  _FabSpec? _fabForRoute(BuildContext ctx) {
    if (currentLocation == '/') {
      return _FabSpec(
        icon: Icons.add,
        tooltip: 'Nueva tarea',
        // markForToday: la tarea aparece en Mi Día vía `date`.
        // reminderToday: false — sin recordatorio por default (el
        // usuario lo agrega explícito con "Elegir" si lo quiere).
        onPressed: () => _quickAddTask(ctx,
            reminderToday: false, markForToday: true),
      );
    }
    if (currentLocation == '/calendar') {
      return _FabSpec(
        icon: Icons.add,
        tooltip: 'Nueva tarea',
        onPressed: () => _quickAddTask(ctx, reminderToday: false),
      );
    }
    if (currentLocation == '/tasks') {
      return _FabSpec(
        icon: Icons.create_new_folder_outlined,
        tooltip: 'Nueva categoría',
        onPressed: () => _newCategory(ctx),
      );
    }
    if (currentLocation.startsWith('/tasks/')) {
      final catId = currentLocation.substring('/tasks/'.length);
      return _FabSpec(
        icon: Icons.add,
        tooltip: 'Nueva tarea en esta categoría',
        onPressed: () => _quickAddTask(ctx, categoryId: catId),
      );
    }
    return null;
  }

  void _quickAddTask(BuildContext ctx,
      {bool reminderToday = false, String? categoryId, bool markForToday = false}) {
    final initialReminder = reminderToday
        ? DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)
        : null;
    showDialog(
      context: ctx,
      builder: (_) => _QuickAddDialog(
        initialReminder: initialReminder,
        initialCategoryId: categoryId,
        markForToday: markForToday,
      ),
    );
  }

  void _newCategory(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => const CategoryEditorDialog(),
    );
  }
}

class _TabSpec {
  final String path;
  final IconData icon;
  final IconData iconSelected;
  final String label;
  const _TabSpec(this.path, this.icon, this.iconSelected, this.label);
}

class _FabSpec {
  const _FabSpec({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
}

class _QuickAddDialog extends ConsumerStatefulWidget {
  const _QuickAddDialog({
    this.initialReminder,
    this.initialCategoryId,
    this.markForToday = false,
  });
  final DateTime? initialReminder;

  /// Si viene del shell con `/tasks/:id`, la categoría ya está fijada
  /// y el dropdown se muestra deshabilitado.
  final String? initialCategoryId;
  final bool markForToday;

  @override
  ConsumerState<_QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends ConsumerState<_QuickAddDialog> {
  final _ctrl = TextEditingController();
  String? _categoryId;
  late DateTime? _reminder;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _reminder = widget.initialReminder;
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save(List categories) async {
    if (_ctrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      if (_reminder != null) {
        await LocalNotifications.instance.requestPermission();
      }
      final repo = ref.read(taskRepositoryProvider);
      // FIX: la categoría es OPCIONAL. '' = Sin categoría.
      final selected = widget.initialCategoryId ??
          ((_categoryId == null || _categoryId!.isEmpty) ? null : _categoryId);
      final created = await repo.create(
        title: _ctrl.text.trim(),
        categoryId: selected,
        reminder: _reminder,
        date: widget.markForToday
            ? (() {
                final now = DateTime.now();
                return DateTime(now.year, now.month, now.day);
              })()
            : null,
      );
      // Refrescar UI: realtime puede tardar ms, esto asegura feedback
      // inmediato (cache local + lista visible).
      ref.invalidate(tasksStreamProvider);
      ref.invalidate(cachedTasksStreamProvider);
      ref.invalidate(categoriesStreamProvider);
      // Si la tarea quedó con id local (no se pudo subir a Supabase),
      // persistir en cache para feedback inmediato en la UI.
      if (created.isLocal) {
        await repo.upsertLocal(created);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Guardada — pendiente de sincronizar'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        // Si fue un error de red, igualmente creamos la tarea local
        // (create() ya la encoló). Mostramos feedback claro.
        if (SyncService.isNetworkError(e)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Guardada — pendiente de sincronizar'),
              duration: Duration(seconds: 2),
            ),
          );
          if (mounted) Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(cachedCategoriesStreamProvider);
    final list = catsAsync.maybeWhen(
      data: (l) => l,
      orElse: () => const [],
    );
    // Si la categoría fue fijada por el shell (ruta /tasks/:id),
    // la buscamos para mostrar su nombre en el dropdown deshabilitado.
    Category? fixedCategory;
    if (widget.initialCategoryId != null) {
      for (final c in list) {
        if (c.id == widget.initialCategoryId) {
          fixedCategory = c;
          break;
        }
      }
    }
    return AlertDialog(
      title: Text(fixedCategory != null
          ? 'Nueva tarea en ${fixedCategory.name}'
          : 'Nueva tarea'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _ctrl,
              decoration: const InputDecoration(labelText: 'Título'),
              autofocus: true,
              onSubmitted: (_) => _save(list),
            ),
            const SizedBox(height: 12),
            if (fixedCategory != null)
              DropdownButtonFormField<String>(
                value: fixedCategory.id,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  DropdownMenuItem(
                    value: fixedCategory.id,
                    child: Text(fixedCategory.name),
                  ),
                ],
                onChanged: null,
              )
            else
              DropdownButtonFormField<String>(
                value: _categoryId ?? '',
                decoration:
                    const InputDecoration(labelText: 'Categoría (opcional)'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Sin categoría',
                        style: TextStyle(fontStyle: FontStyle.italic)),
                  ),
                  for (final c in list)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(_reminder == null
                      ? (widget.markForToday ? 'Aparece en Mi Día (sin recordatorio)' : 'Sin recordatorio (no aparece en Mi Día)')
                      : 'Recordatorio: ${_reminder!.day}/${_reminder!.month}/${_reminder!.year} ${_reminder!.hour.toString().padLeft(2, '0')}:${_reminder!.minute.toString().padLeft(2, '0')}'),
                ),
                if (_reminder != null)
                  TextButton(
                    onPressed: () => setState(() => _reminder = null),
                    child: const Text('Quitar'),
                  ),
                TextButton(
                  onPressed: () async {
                    final now = DateTime.now();
                    final d = await showDatePicker(
                      context: context,
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 365)),
                      initialDate: _reminder ?? now,
                    );
                    if (d == null) return;
                    if (!context.mounted) return;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_reminder ?? now),
                    );
                    if (t == null) return;
                    setState(() => _reminder = DateTime(
                          d.year, d.month, d.day, t.hour, t.minute,
                        ));
                  },
                  child: const Text('Elegir'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _saving ? null : () => _save(list),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Barra de navegación horizontal deslizable estilo terminal / rueda.
///
/// Evita que 6 destinos compitan por ancho de pantalla provocando quiebres
/// de línea ("Calendari\no"). Cada pestaña tiene espacio amplio para su
/// etiqueta y la barra auto-centra la pestaña activa al cambiar de pantalla.
class _ScrollableTerminalNavBar extends StatefulWidget {
  const _ScrollableTerminalNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.tabs,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<_TabSpec> tabs;

  @override
  State<_ScrollableTerminalNavBar> createState() =>
      _ScrollableTerminalNavBarState();
}

class _ScrollableTerminalNavBarState extends State<_ScrollableTerminalNavBar> {
  final ScrollController _scrollController = ScrollController();
  static const double _tabWidth = 84.0;

  bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToIndex(widget.selectedIndex, animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant _ScrollableTerminalNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _scrollToIndex(widget.selectedIndex, animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index, {required bool animate}) {
    if (_isDesktop || !_scrollController.hasClients) return;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final targetOffset =
        (index * _tabWidth) + (_tabWidth / 2) - (screenWidth / 2);
    final clamped = targetOffset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    if (animate) {
      _scrollController.animateTo(
        clamped,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = TerminalTheme.lineOf(context);
    final panel = TerminalTheme.panelOf(context);
    final accent = TerminalTheme.accentOf(context);
    final muted = TerminalTheme.mutedOf(context);

    final navContent = _isDesktop
        ? Row(
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                Expanded(
                  child: _TerminalNavTab(
                    tab: widget.tabs[i],
                    selected: i == widget.selectedIndex,
                    width: null,
                    accent: accent,
                    muted: muted,
                    onTap: () => widget.onDestinationSelected(i),
                  ),
                ),
            ],
          )
        : SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.tabs.length; i++)
                  _TerminalNavTab(
                    tab: widget.tabs[i],
                    selected: i == widget.selectedIndex,
                    width: _tabWidth,
                    accent: accent,
                    muted: muted,
                    onTap: () => widget.onDestinationSelected(i),
                  ),
              ],
            ),
          );

    return Container(
      decoration: BoxDecoration(
        color: panel,
        border: Border(top: BorderSide(color: line, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: navContent,
        ),
      ),
    );
  }
}

class _TerminalNavTab extends StatelessWidget {
  const _TerminalNavTab({
    required this.tab,
    required this.selected,
    required this.width,
    required this.accent,
    required this.muted,
    required this.onTap,
  });

  final _TabSpec tab;
  final bool selected;
  final double? width;
  final Color accent;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? accent : muted;

    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: SizedBox(
        width: width,
        height: 64,
        child: InkWell(
          onTap: onTap,
          splashColor: accent.withValues(alpha: 0.15),
          highlightColor: accent.withValues(alpha: 0.08),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: context.motion.resolve(context, context.motion.fast),
                curve: context.motion.enterCurve,
                width: selected ? 26 : 0,
                height: 2,
                color: selected ? accent : Colors.transparent,
              ),
              const SizedBox(height: 6),
              Icon(
                selected ? tab.iconSelected : tab.icon,
                size: 21,
                color: color,
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: TerminalTheme.monoFamily,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: color,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
