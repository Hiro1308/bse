import 'package:material_ui/material_ui.dart';
import 'package:bse/shared/widgets/bse_logo.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/data/repos/auth_repo.dart';
import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Lista de tus grupos. Con [archived] muestra los que archivaste.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key, this.archived = false});

  final bool archived;

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final groupsRepo = GroupsRepo();
  final authRepo = AuthRepo();

  late Future<List<Map<String, dynamic>>> _groupsF;

  void _reload() {
    _groupsF = groupsRepo.listMyGroups(archived: widget.archived);
  }

  void _snack(SnackBar bar) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(bar);
  }

  /// Archiva o desarchiva (para todos) y recarga la lista.
  Future<void> _setArchived(String id, String name, bool archive,
      {bool offerUndo = true}) async {
    try {
      await groupsRepo.setArchived(id, archive);
    } catch (e) {
      if (mounted) {
        _snack(SnackBar(
            content: Text(archive
                ? 'No se pudo archivar: $e'
                : 'No se pudo desarchivar: $e')));
      }
      return;
    }
    if (!mounted) return;
    setState(_reload);
    _snack(SnackBar(
      content: Text(archive
          ? '"$name" archivado para todos'
          : '"$name" vuelve a Mis grupos'),
      action: offerUndo
          ? SnackBarAction(
              label: 'Deshacer',
              onPressed: () =>
                  _setArchived(id, name, !archive, offerUndo: false),
            )
          : null,
    ));
  }

  /// Toque largo sobre un grupo: archivar o desarchivar.
  Future<void> _groupOptions(String id, String name) async {
    final archive = !widget.archived;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(name, style: PixelFonts.title(size: 12)),
              const SizedBox(height: 6),
              Text(
                archive
                    ? 'Pasa a Archivados para todos los miembros. No se '
                        'borra nada y cualquiera lo puede desarchivar.'
                    : 'Vuelve a Mis grupos para todos.',
                style: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
              ),
              const SizedBox(height: 14),
              PixelButton(
                glyph: PixelGlyphs.chest,
                label: archive ? 'Archivar' : 'Desarchivar',
                expand: true,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && mounted) await _setArchived(id, name, archive);
  }

  /// Pull-to-refresh: recarga y espera (los errores los muestra la lista).
  Future<void> _refresh() async {
    setState(_reload);
    try {
      await _groupsF;
    } catch (_) {}
  }

  /// Abre una pantalla y al volver recarga (grupo creado, borrado o dejado).
  Future<void> _openAndReload(String location) async {
    await context.push(location);
    if (mounted) setState(_reload);
  }

  @override
  void initState() {
    super.initState();
    _reload();
    // Sube tu avatar a Supabase si todavía no está, para que otros vean tu ícono.
    if (!widget.archived) ProfileRepo().syncAvatar();
  }

  @override
  Widget build(BuildContext context) {
    final archived = widget.archived;
    return PixelScaffold(
      title: archived ? 'Archivados' : 'Mis grupos',
      leadingActions: [
        if (!archived) ...[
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
      ],
      actions: [
        if (!archived)
          PixelIconButton(
            tooltip: 'Grupos archivados',
            glyph: PixelGlyphs.chest,
            onPressed: () => _openAndReload('/groups/archived'),
          ),
        if (!archived)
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
      floatingActionButton: archived
          ? null
          : PixelButton(
              glyph: PixelGlyphs.plus,
              label: 'Nuevo grupo',
              onPressed: () => _openAndReload('/groups/create'),
            ),
      body: Stack(
        children: [
          Positioned.fill(
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: PixelColors.goldDark,
              backgroundColor: PixelColors.parchment,
              child: FutureBuilder(
                future: _groupsF,
                builder: (context, snap) {
                  // Al recargar se conservan los datos anteriores en pantalla.
                  if (!snap.hasData && !snap.hasError) {
                    return const PixelLoadingView(label: 'Cargando grupos…');
                  }
                  if (snap.hasError && !snap.hasData) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        PixelNotice(
                          'Error: ${snap.error}',
                          kind: PixelNoticeKind.error,
                          margin: const EdgeInsets.all(16),
                        ),
                      ],
                    );
                  }
                  final items = snap.data ?? const [];
                  if (items.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
                      children: [
                        if (!archived) const _LogoHeader(),
                        PixelNotice(
                          archived
                              ? 'No tenés grupos archivados. Para archivar '
                                  'uno, mantené apretado el grupo en Mis grupos.'
                              : 'Todavía no tenés grupos. Si te agregaron a '
                                  'uno, deslizá hacia abajo para actualizar.',
                          margin: const EdgeInsets.all(16),
                        ),
                      ],
                    );
                  }
                  // En Mis grupos el primer ítem es el logo.
                  final offset = archived ? 0 : 1;
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
                    itemCount: items.length + offset,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index < offset) return const _LogoHeader();
                      final i = index - offset;
                      final g = (items[i]['groups'] as Map<String, dynamic>);
                      final id = g['id'] as String;
                      final name = (g['name'] ?? 'Grupo') as String;
                      final members = _memberNames(g);

                      return PixelCard(
                        onTap: () => _openAndReload('/groups/$id'),
                        onLongPress: () => _groupOptions(id, name),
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
                          trailing: const PixelGlyph(PixelGlyphs.arrowRight,
                              size: 14),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          // Firma y versión, abajo a la izquierda (el botón va a la derecha).
          if (!archived)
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
