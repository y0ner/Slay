import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../data/sync/finance_sync_service.dart';
import '../../theme/finance_theme.dart';

/// Cierra la sesión en Slay Finanzas. Cerrar sesión borra los datos locales,
/// así que antes se intenta subir lo pendiente y se avisa si quedó algo.
class FinanceLogoutButton extends ConsumerStatefulWidget {
  const FinanceLogoutButton({super.key});

  @override
  ConsumerState<FinanceLogoutButton> createState() =>
      _FinanceLogoutButtonState();
}

class _FinanceLogoutButtonState extends ConsumerState<FinanceLogoutButton> {
  bool _busy = false;

  Future<void> _signOut() async {
    setState(() => _busy = true);
    final service = ref.read(financeSyncServiceProvider);
    final auth = ref.read(authRepositoryProvider);
    await service?.syncNow().timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
    final pending = await service?.pendingCount() ?? 0;
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: Text(
          pending == 0
              ? 'Tus datos están guardados en tu cuenta. Al volver a entrar '
                    'aparecerán de nuevo.'
              : 'Hay $pending cambios sin subir. Si cierras sesión ahora se '
                    'perderán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: FinanceColors.expense),
            child: Text(pending == 0 ? 'Salir' : 'Salir y perderlos'),
          ),
        ],
      ),
    );
    // El router lleva al login en cuanto la sesión queda cerrada.
    if (confirmed == true) await auth.signOut();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const Key('finance_logout'),
      onPressed: _busy ? null : _signOut,
      icon: const Icon(Icons.logout, size: 16),
      label: Text(_busy ? 'Guardando…' : 'Cerrar sesión'),
      style: OutlinedButton.styleFrom(foregroundColor: FinanceColors.expense),
    );
  }
}
