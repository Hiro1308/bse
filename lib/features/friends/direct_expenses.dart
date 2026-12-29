import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bse/data/repos/groups_repo.dart';

/// Abre los gastos solo entre vos y [friendId] (grupo directo oculto, fuera
/// de Grupos). Ahí se agregan gastos y se paga igual que en un grupo.
/// Completa cuando volvés de esa pantalla.
Future<void> openDirectExpenses(BuildContext context, String friendId) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final gid = await GroupsRepo().getOrCreateDirectGroup(friendId);
    if (!context.mounted) return;
    await context.push('/groups/$gid');
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('No se pudieron abrir los gastos: $e')),
    );
  }
}
