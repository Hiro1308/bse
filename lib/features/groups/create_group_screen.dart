import 'package:bse/core/supabase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final repo = GroupsRepo();
  final _name = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Poné un nombre');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final s = AppSupabase.client.auth.currentSession;
      print('session: ${s?.accessToken.substring(0, 20)}');
      print('uid: ${AppSupabase.client.auth.currentUser?.id}');

      final id = await repo.createGroup(name: name);
      if (mounted) context.go('/groups/$id');
    } catch (e) {
      print(e);
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Crear grupo',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PixelCard(
            title: 'Nuevo grupo',
            rivets: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  style: PixelFonts.body(),
                  decoration:
                      const InputDecoration(labelText: 'Nombre del grupo'),
                  onSubmitted: (_) => _loading ? null : _create(),
                ),
                const SizedBox(height: 14),
                if (_error != null)
                  PixelNotice(
                    _error!,
                    kind: PixelNoticeKind.error,
                    margin: const EdgeInsets.only(bottom: 12),
                  ),
                PixelButton(
                  label: 'Crear',
                  glyph: PixelGlyphs.plus,
                  expand: true,
                  loading: _loading,
                  onPressed: _loading ? null : _create,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
