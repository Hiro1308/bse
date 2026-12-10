import 'package:flutter/material.dart';
import 'package:bse/shared/widgets/bse_logo.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/data/repos/auth_repo.dart';
import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final groupsRepo = GroupsRepo();
  final authRepo = AuthRepo();

  @override
  void initState() {
    super.initState();
    // Sube tu avatar a Supabase si todavía no está, para que otros vean tu ícono.
    ProfileRepo().syncAvatar();
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Mis grupos',
      leadingActions: [
        PixelIconButton(
          tooltip: 'Tu perfil',
          glyph: PixelGlyphs.helmet,
          onPressed: () => context.push('/avatar'),
        ),
        PixelIconButton(
          tooltip: 'Amigos',
          glyph: PixelGlyphs.friends,
          onPressed: () => context.push('/friends'),
        ),
      ],
      actions: [
        PixelIconButton(
          tooltip: 'Salir',
          glyph: PixelGlyphs.logout,
          style: PixelStyle.danger,
          onPressed: () async {
            await authRepo.signOut();
            if (context.mounted) context.go('/login');
          },
        ),
      ],
      floatingActionButton: PixelButton(
        glyph: PixelGlyphs.plus,
        label: 'Nuevo grupo',
        onPressed: () => context.push('/groups/create'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder(
              future: groupsRepo.listMyGroups(),
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const PixelLoadingView(label: 'Cargando grupos…');
                }
                if (snap.hasError) {
                  return Center(
                    child: PixelNotice(
                      'Error: ${snap.error}',
                      kind: PixelNoticeKind.error,
                      margin: const EdgeInsets.all(16),
                    ),
                  );
                }
                final items = snap.data ?? const [];
                if (items.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
                    children: const [
                      _LogoHeader(),
                      PixelNotice(
                        'Todavía no tenés grupos',
                        margin: EdgeInsets.all(16),
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
                  // El primer ítem es el logo.
                  itemCount: items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index == 0) return const _LogoHeader();
                    final i = index - 1;
                    final g = (items[i]['groups'] as Map<String, dynamic>);
                    final id = g['id'] as String;
                    final name = (g['name'] ?? 'Grupo') as String;
                    final members = _memberNames(g);

                    return PixelCard(
                      onTap: () => context.push('/groups/$id'),
                      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                      child: PixelListTile(
                        leading: const PixelSlot(
                          padding: EdgeInsets.all(6),
                          child: PixelGlyph(PixelGlyphs.shield,
                              size: 22, color: PixelColors.woodLight),
                        ),
                        title: name,
                        subtitle:
                            members.isEmpty ? 'Sin participantes' : members,
                        trailing:
                            const PixelGlyph(PixelGlyphs.arrowRight, size: 14),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Firma y versión, abajo a la izquierda (el botón va a la derecha).
          const Positioned(left: 14, bottom: 14, child: _Credits()),
        ],
      ),
    );
  }

  /// "Ana, Pedro, Walter" a partir de groups.group_members.profiles.display_name.
  static String _memberNames(Map<String, dynamic> group) {
    final rows = (group['group_members'] as List?) ?? const [];
    final names = rows
        .map((r) => ((r as Map)['profiles'] as Map?)?['display_name'])
        .whereType<String>()
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names.join(', ');
  }
}

/// Logo arriba de la lista de grupos: 3/4 del ancho (máx. 420).
class _LogoHeader extends StatelessWidget {
  const _LogoHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: LayoutBuilder(
        builder: (context, c) => Center(
          child: BseLogo(width: (c.maxWidth * 0.75).clamp(0, 420).toDouble()),
        ),
      ),
    );
  }
}

/// "by Hiro" + versión de la app.
class _Credits extends StatelessWidget {
  const _Credits();

  static const version = '0.1.0'; // mantener igual que pubspec.yaml

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size, Color color) =>
        PixelFonts.body(size: size, color: color).copyWith(
          shadows: const [
            Shadow(color: Color(0xFF1E120A), offset: Offset(1, 1))
          ],
        );
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('by Hiro', style: style(20, PixelColors.parchment)),
          Text('v$version', style: style(17, PixelColors.woodLight)),
        ],
      ),
    );
  }
}
