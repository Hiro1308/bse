import 'package:material_ui/material_ui.dart';

import 'package:bse/avatar/avatar_head_icon.dart';

/// Ícono de un invitado (sin cuenta): la inicial en un recuadro, para
/// distinguirlo de las cabezas de avatar de los usuarios.
class GuestIcon extends StatelessWidget {
  const GuestIcon({super.key, required this.name, this.size = 32});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => AvatarHeadIcon(
      config: null, fallbackName: name, size: size, framed: true);
}

/// Pide el nombre de un invitado nuevo. Devuelve null si se cancela.
Future<String?> askGuestName(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _GuestNameDialog(),
  );
}

class _GuestNameDialog extends StatefulWidget {
  const _GuestNameDialog();

  @override
  State<_GuestNameDialog> createState() => _GuestNameDialogState();
}

class _GuestNameDialogState extends State<_GuestNameDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Poné un nombre');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar invitado'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Alguien que no usa la app. Solo existe en este grupo.'),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            autofocus: true,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Nombre', errorText: _error),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: const Text('Agregar')),
      ],
    );
  }
}
