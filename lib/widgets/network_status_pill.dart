import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/terminal_theme.dart';
import '../data/sync/sync_service.dart';
import '../data/sync/sync_state.dart';

/// Cápsula flotante de estado de red estilo HUD terminal.
///
/// Flota centrada en la parte superior con ancho ajustado a su contenido,
/// respetando el diseño brutalista/terminal de Slay (borde 1px, esquinas
/// cuadradas, colores semánticos, tipografía monoespaciada limpia sin
/// artefactos de subrayado).
///
/// Estados:
/// - **offline** → LED rojo (`heart`), ícono `wifi_off`.
/// - **syncing** → LED ámbar (`building`), ícono `sync` rotando.
/// - **synced** (2s) → LED verde (`ok`), ícono `cloud_done`.
/// - **error** → LED naranja (`accent`), ícono `cloud_off` + "N ops pendientes".
/// - **idle** → oculto.
class NetworkStatusPill extends ConsumerWidget {
  const NetworkStatusPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(syncStatusProvider);
    final status = async.maybeWhen(
      data: (s) => s,
      orElse: () => const SyncStatus(
        isOnline: true,
        state: SyncState.idle,
        pendingCount: 0,
      ),
    );

    Color dotColor;
    IconData icon = Icons.cloud_done_rounded;
    String text = '';
    bool spinning = false;

    if (!status.isOnline) {
      dotColor = TerminalTheme.heartOf(context);
      icon = Icons.wifi_off_rounded;
      text = status.pendingCount > 0
          ? 'sin internet · ${status.pendingCount} pendientes'
          : 'sin internet';
    } else if (status.state == SyncState.syncing) {
      dotColor = TerminalTheme.buildingOf(context);
      icon = Icons.sync_rounded;
      text = 'sincronizando…';
      spinning = true;
    } else if (status.state == SyncState.synced) {
      dotColor = TerminalTheme.okOf(context);
      icon = Icons.cloud_done_rounded;
      text = 'sincronizado';
    } else if (status.state == SyncState.error) {
      dotColor = TerminalTheme.accentOf(context);
      icon = Icons.cloud_off_rounded;
      text = '${status.pendingCount} pendientes';
    } else {
      // idle → oculto.
      return const SizedBox.shrink(key: ValueKey('hidden'));
    }

    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        reverseDuration: const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final offsetAnim = Tween<Offset>(
            begin: const Offset(0, -0.6),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));

          return FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: offsetAnim,
              child: child,
            ),
          );
        },
        child: SafeArea(
          key: ValueKey('${status.isOnline}-${status.state}-${status.pendingCount}'),
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 10, left: 16, right: 16),
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                  decoration: BoxDecoration(
                    color: TerminalTheme.panelOf(context),
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: TerminalTheme.lineOf(context),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Micro indicador LED de 6x6 con color semántico
                      Container(width: 6, height: 6, color: dotColor),
                      const SizedBox(width: 8),
                      spinning
                          ? _SpinningIcon(icon: icon, color: dotColor)
                          : Icon(icon, size: 14, color: dotColor),
                      const SizedBox(width: 8),
                      Text(
                        text,
                        style: TextStyle(
                          fontFamily: TerminalTheme.monoFamily,
                          color: TerminalTheme.fgOf(context),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          letterSpacing: 0.3,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinningIcon extends StatefulWidget {
  const _SpinningIcon({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  State<_SpinningIcon> createState() => _SpinningIconState();
}

class _SpinningIconState extends State<_SpinningIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))
        ..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _ctrl,
      child: Icon(widget.icon, size: 14, color: widget.color),
    );
  }
}
