import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'group_tasks_section.dart';
import 'guests.dart';
import 'package:bse/features/expenses/expense_items.dart';
import 'package:bse/features/friends/friend_balances.dart';
import 'package:bse/core/format.dart';
import 'package:bse/data/repos/balances_repo.dart';
import 'package:bse/data/repos/expenses_repo.dart';
import 'package:bse/data/repos/friend_balances_repo.dart';
import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Colores de saldo sobre pergamino.
const _owesColor = PixelColors.hp;
const _owedColor = PixelColors.herbDark;

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  final expensesRepo = ExpensesRepo();
  final balancesRepo = BalancesRepo();
  final groupsRepo = GroupsRepo();

  late Future<List<Map<String, dynamic>>> _expensesF;
  late Future<List<Map<String, dynamic>>> _balancesF;
  late Future<List<Map<String, dynamic>>> _membersF;
  late Future<List<Map<String, dynamic>>> _guestsF;
  late Future<List<Map<String, dynamic>>> _settlementsF;
  // Combinados una sola vez por recarga: si se crearan en build(), cada
  // setState (buscar, "Por persona", etc.) los recargaría y la lista
  // saltaría al principio.
  late Future<List<dynamic>> _summaryF;
  late Future<List<dynamic>> _balancesDebtsF;

  // Personas desplegadas en "Por persona" (para la flecha arriba/abajo).
  final Set<String> _expandedPersons = {};
  String? _groupName;
  String? _createdBy;
  bool? _archived; // null mientras carga
  bool _deleting = false;

  /// Grupo directo: gastos solo entre dos amigos (se abre desde Amigos).
  /// Sin tareas, miembros, invitados, archivar ni borrar.
  bool _direct = false;

  // Solo en grupos directos: el amigo y los saldos sumando todos los grupos.
  String? _friendId;
  Future<List<PersonBalance>>? _overallF;

  // filtros / agrupación de gastos
  bool groupByPerson = false;
  String query = '';

  @override
  void initState() {
    super.initState();
    _refresh();
    _loadName();
  }

  /// Archiva o desarchiva el grupo para todos sus miembros.
  Future<void> _toggleArchived() async {
    final archive = _archived != true;
    final name = _groupName ?? 'el grupo';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(archive ? 'Archivar grupo' : 'Desarchivar grupo'),
        content: Text(archive
            ? '¿Archivar "$name"? Pasa a Archivados para todos los miembros. '
                'No se borra nada y cualquiera lo puede desarchivar.'
            : '¿Desarchivar "$name"? Vuelve a Mis grupos para todos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(archive ? 'Archivar' : 'Desarchivar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await groupsRepo.setArchived(widget.groupId, archive);
      if (!mounted) return;
      setState(() => _archived = archive);
      _snack(archive
          ? '"$name" archivado para todos'
          : '"$name" vuelve a Mis grupos');
    } catch (e) {
      if (!mounted) return;
      _snack('No se pudo ${archive ? 'archivar' : 'desarchivar'}: $e');
    }
  }

  Future<void> _loadName() async {
    try {
      final group = await groupsRepo.getGroup(widget.groupId);
      if (!mounted || group == null) return;
      final direct = group['direct_key'] != null;
      String? name = group['name'] as String?;
      if (direct) {
        // Gastos entre dos amigos: el título es el nombre del otro.
        final me = Supabase.instance.client.auth.currentUser?.id;
        final members = await _membersF;
        final other = members.firstWhere(
          (m) => m['user_id'] != me,
          orElse: () => const {},
        );
        final otherName = (other['profiles'] as Map?)?['display_name'];
        name = otherName == null ? 'Gastos entre amigos' : 'Vos y $otherName';
        if (!mounted) return;
        _friendId = other['user_id']?.toString();
        if (_friendId != null) _overallF = FriendBalancesRepo().listBalances();
      }
      setState(() {
        _direct = direct;
        _groupName = name;
        _createdBy = group['created_by'] as String?;
        _archived = group['archived_at'] != null;
      });
    } catch (_) {
      // Si falla, queda el título genérico.
    }
  }

  bool get _isCreator =>
      _createdBy != null &&
      _createdBy == Supabase.instance.client.auth.currentUser?.id;

  Future<void> _deleteGroup() async {
    final name = _groupName ?? 'este grupo';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar grupo'),
        content:
            Text('¿Borrar "$name"? Se borran también sus miembros, invitados, '
                'tareas, gastos y pagos. No se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await groupsRepo.deleteGroup(widget.groupId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Grupo "$name" borrado')));
      // Volver a la lista (que se recarga al volver).
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/groups');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No se pudo borrar: $e')));
    }
  }

  Future<void> _leaveGroup() async {
    final name = _groupName ?? 'este grupo';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Salir del grupo'),
        content: Text('¿Salir de "$name"? Tus gastos y tu saldo quedan en el '
            'grupo (el resto puede marcar tus deudas como saldadas) y tus '
            'tareas pendientes pasan a ser para todos.'
            '${_isCreator ? ' El grupo pasa a otro miembro; si sos el último, se borra.' : ''}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final deleted = await groupsRepo.leaveGroup(widget.groupId);
      if (!mounted) return;
      _snack(deleted
          ? 'Saliste de "$name" y se borró (eras el último)'
          : 'Saliste de "$name"');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/groups');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Opciones al tocar un gasto: editar o borrar.
  Future<void> _expenseOptions(Map<String, dynamic> e) async {
    final id = (e['id'] ?? '').toString();
    final desc = (e['description'] ?? 'Gasto').toString();
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(desc, style: PixelFonts.title(size: 12)),
              const SizedBox(height: 4),
              Text(Fmt.money((e['total'] as num?) ?? 0),
                  style:
                      PixelFonts.body(size: 20, color: PixelColors.inkMuted)),
              const SizedBox(height: 10),
              Flexible(child: _ExpenseDetailBody(expenseId: id)),
              const SizedBox(height: 14),
              PixelButton(
                glyph: PixelGlyphs.edit,
                label: 'Editar',
                expand: true,
                onPressed: () => Navigator.pop(ctx, 'edit'),
              ),
              const SizedBox(height: 8),
              PixelButton(
                glyph: PixelGlyphs.trash,
                label: 'Borrar',
                style: PixelStyle.danger,
                expand: true,
                onPressed: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null || id.isEmpty) return;

    if (choice == 'edit') {
      await context.push('/groups/${widget.groupId}/expense/$id/edit');
      if (mounted) setState(_refresh);
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar gasto'),
        content: Text('¿Borrar "$desc"? Los saldos se recalculan. '
            'No se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await expensesRepo.deleteExpense(id);
      if (!mounted) return;
      _snack('Gasto "$desc" borrado');
      setState(_refresh);
    } catch (e) {
      if (mounted) _snack('No se pudo borrar: $e');
    }
  }

  Future<void> _undoSettlement(String id, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deshacer'),
        content: Text('¿Deshacer "$label"? La deuda vuelve a aparecer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Deshacer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await balancesRepo.deleteSettlement(id);
      if (!mounted) return;
      setState(_refresh);
    } catch (e) {
      if (mounted) _snack('No se pudo deshacer: $e');
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addGuest() async {
    final name = await askGuestName(context);
    if (name == null || !mounted) return;
    try {
      await groupsRepo.addGuest(widget.groupId, name);
      if (!mounted) return;
      setState(_refresh);
    } catch (e) {
      if (mounted) _snack('No se pudo agregar: $e');
    }
  }

  Future<void> _deleteGuest(String guestId, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar invitado'),
        content: Text('¿Quitar a "$name" del grupo? Solo se puede si todavía '
            'no tiene gastos ni pagos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await groupsRepo.deleteGuest(guestId);
      if (!mounted) return;
      setState(_refresh);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      // 23503 = violación de FK: tiene gastos o pagos.
      _snack(e.code == '23503'
          ? '"$name" tiene gastos o pagos, no se puede quitar'
          : 'No se pudo quitar: ${e.message}');
    } catch (e) {
      if (mounted) _snack('No se pudo quitar: $e');
    }
  }

  void _refresh() {
    _expensesF = expensesRepo.listExpenses(widget.groupId);
    _balancesF = balancesRepo.getGroupBalances(widget.groupId);
    _membersF = groupsRepo.listMembers(widget.groupId);
    _guestsF = groupsRepo.listGuests(widget.groupId);
    _settlementsF = balancesRepo.listSettlements(widget.groupId);
    final debtsF = balancesRepo.getGroupDebts(widget.groupId);
    _summaryF = Future.wait([_expensesF, _balancesF, debtsF]);
    _balancesDebtsF = Future.wait([_balancesF, debtsF]);
    if (_friendId != null) _overallF = FriendBalancesRepo().listBalances();
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: _groupName ?? 'Grupo',
      actions: [
        PixelIconButton(
          tooltip: 'Actualizar',
          glyph: PixelGlyphs.refresh,
          onPressed: () => setState(_refresh),
        ),
        if (_archived != null && !_direct)
          PixelIconButton(
            tooltip: _archived! ? 'Desarchivar grupo' : 'Archivar grupo',
            glyph: PixelGlyphs.chest,
            onPressed: _deleting ? null : _toggleArchived,
          ),
        // Todos los miembros son admin: cualquiera puede borrar el grupo.
        if (_createdBy != null && !_direct)
          PixelIconButton(
            tooltip: 'Borrar grupo',
            glyph: PixelGlyphs.trash,
            style: PixelStyle.danger,
            onPressed: _deleting ? null : _deleteGroup,
          ),
        if (_createdBy != null && !_direct)
          PixelIconButton(
            tooltip: 'Salir del grupo',
            glyph: PixelGlyphs.logout,
            style: PixelStyle.danger,
            onPressed: _deleting ? null : _leaveGroup,
          ),
      ],
      // SingleChildScrollView + Column: mantiene vivas las secciones al
      // scrollear (ListView las descartaba y recargaban al volver a verse).
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_direct) ...[
              GroupTasksSection(
                groupId: widget.groupId,
                membersFuture: _membersF,
              ),
              const SizedBox(height: 18),
            ],

            // El total general va solo acá; en un grupo, solo lo del grupo.
            if (_direct && _overallF != null) ...[
              FriendOverallCard(
                future: _overallF!,
                friendId: _friendId!,
                currentGroupId: widget.groupId,
                onReturn: () => setState(_refresh),
              ),
              const SizedBox(height: 18),
              const PixelSectionTitle('Solo entre ustedes'),
            ],

            _YourSummaryCard(dataFuture: _summaryF),
            const SizedBox(height: 14),

            _BalancesByPersonCard(
              groupId: widget.groupId,
              dataFuture: _balancesDebtsF,
              onPaid: () => setState(_refresh),
            ),
            const SizedBox(height: 14),
            _SettlementsCard(
              settlementsFuture: _settlementsF,
              onUndo: _undoSettlement,
            ),

            if (!_direct) ...[
              const SizedBox(height: 14),
              PixelSectionTitle(
                'Miembros',
                trailing: PixelButton(
                  glyph: PixelGlyphs.personAdd,
                  label: 'Agregar',
                  style: PixelStyle.parchment,
                  textSize: 8,
                  depth: 3,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onPressed: () =>
                      context.push('/groups/${widget.groupId}/members/add'),
                ),
              ),
              _MembersChips(membersFuture: _membersF),
              const SizedBox(height: 14),
              PixelSectionTitle(
                'Invitados',
                trailing: PixelButton(
                  glyph: PixelGlyphs.plus,
                  label: 'Invitado',
                  style: PixelStyle.parchment,
                  textSize: 8,
                  depth: 3,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onPressed: _addGuest,
                ),
              ),
              _GuestChips(guestsFuture: _guestsF, onTap: _deleteGuest),
            ],

            const SizedBox(height: 18),
            const PixelSectionTitle('Gastos'),

            PixelButton(
              glyph: PixelGlyphs.plus,
              label: 'Agregar gasto',
              expand: true,
              onPressed: () async {
                await context.push('/groups/${widget.groupId}/expense/create');
                if (context.mounted) setState(_refresh);
              },
            ),

            const SizedBox(height: 14),

            // buscador + toggle
            Row(
              children: [
                Expanded(
                  child: TextField(
                    style: PixelFonts.body(),
                    decoration: const InputDecoration(
                      labelText: 'Buscar gasto…',
                      prefixIcon: PixelFieldIcon(PixelGlyphs.search),
                    ),
                    onChanged: (v) =>
                        setState(() => query = v.trim().toLowerCase()),
                  ),
                ),
                const SizedBox(width: 8),
                PixelButton(
                  label: 'Por persona',
                  textSize: 8,
                  depth: 3,
                  selected: groupByPerson,
                  style: groupByPerson ? PixelStyle.gold : PixelStyle.parchment,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                  onPressed: () =>
                      setState(() => groupByPerson = !groupByPerson),
                ),
              ],
            ),
            const SizedBox(height: 12),

            FutureBuilder(
              future: _expensesF,
              builder: (context, snap) {
                if (!snap.hasData && !snap.hasError) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: PixelLoader()),
                  );
                }
                if (snap.hasError) {
                  return PixelNotice('Error: ${snap.error}',
                      kind: PixelNoticeKind.error);
                }
                final items = snap.data ?? const [];

                if (items.isEmpty) {
                  return const PixelNotice('Todavía no hay gastos');
                }

                String payerName(Map<String, dynamic> e) {
                  final who = (e['profiles'] as Map?)?['display_name'] ??
                      (e['guest'] as Map?)?['name'];
                  return (who ?? 'Alguien').toString();
                }

                bool payerIsGuest(Map<String, dynamic> e) =>
                    e['paid_by_guest'] != null;
                String payerId(Map<String, dynamic> e) =>
                    (e['paid_by'] ?? e['paid_by_guest'] ?? '').toString();

                bool matchesFilters(Map<String, dynamic> e) {
                  if (query.isEmpty) return true;
                  final desc =
                      (e['description'] ?? '').toString().toLowerCase();
                  final who = payerName(e).toLowerCase();
                  return desc.contains(query) || who.contains(query);
                }

                final filtered = items.where(matchesFilters).toList();

                if (filtered.isEmpty) {
                  return const PixelNotice(
                      'No hay resultados con esos filtros');
                }

                // lista plana
                if (!groupByPerson) {
                  return Column(
                    children: filtered.map((e) {
                      final who = payerName(e);
                      return PixelCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                        child: PixelListTile(
                          leading: _ParticipantIcon(
                            id: payerId(e),
                            name: who,
                            isGuest: payerIsGuest(e),
                            size: 36,
                          ),
                          title: (e['description'] ?? 'Gasto').toString(),
                          subtitle: 'Pagó: $who',
                          onTap: () => _expenseOptions(e),
                          trailing: Text(
                            Fmt.money(e['total'] ?? 0),
                            style: PixelFonts.display(size: 10),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }

                // agrupado por persona
                final Map<String, List<Map<String, dynamic>>> grouped = {};
                for (final e in filtered) {
                  final who = payerName(e);
                  grouped.putIfAbsent(who, () => []).add(e);
                }

                final persons = grouped.keys.toList()
                  ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

                return Column(
                  children: persons.map((person) {
                    final list = grouped[person]!;
                    final totalPerson = list.fold<num>(
                      0,
                      (a, e) => a + ((e['total'] as num?) ?? 0),
                    );

                    return PixelCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 2, vertical: 2),
                      child: ExpansionTile(
                        onExpansionChanged: (open) => setState(() => open
                            ? _expandedPersons.add(person)
                            : _expandedPersons.remove(person)),
                        trailing: PixelGlyph(
                          _expandedPersons.contains(person)
                              ? PixelGlyphs.chevronUp
                              : PixelGlyphs.chevronDown,
                          size: 14,
                          color: PixelColors.woodLight,
                        ),
                        leading: _ParticipantIcon(
                          id: payerId(list.first),
                          name: person,
                          isGuest: payerIsGuest(list.first),
                          tappable: false,
                        ),
                        title: Text(person, style: PixelFonts.body(size: 23)),
                        subtitle: Text(
                          '${list.length} gasto(s) • Total: ${Fmt.money(totalPerson)}',
                          style: PixelFonts.body(
                              size: 19, color: PixelColors.inkMuted),
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        children: list.map((e) {
                          return PixelListTile(
                            dense: true,
                            onTap: () => _expenseOptions(e),
                            title: (e['description'] ?? 'Gasto').toString(),
                            trailing: Text(
                              Fmt.money(e['total'] ?? 0),
                              style: PixelFonts.display(size: 9),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Card cargando / con error, compartida por los resúmenes.
class _StatusCard extends StatelessWidget {
  const _StatusCard.loading(this.text) : error = false;
  const _StatusCard.error(this.text) : error = true;

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    if (error) return PixelNotice(text, kind: PixelNoticeKind.error);
    return PixelCard(
      child: Row(
        children: [
          const PixelLoader(size: 6, color: PixelColors.goldDark),
          const SizedBox(width: 14),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// CARD 1: Tu resumen
class _YourSummaryCard extends StatelessWidget {
  /// [gastos, balances, deudas]
  final Future<List<dynamic>> dataFuture;

  const _YourSummaryCard({required this.dataFuture});

  @override
  Widget build(BuildContext context) {
    final uid = Supabase.instance.client.auth.currentUser?.id;

    return FutureBuilder<List<dynamic>>(
      future: dataFuture,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) {
          return const _StatusCard.loading('Cargando tu resumen…');
        }

        if (snap.hasError) {
          return _StatusCard.error('Error resumen: ${snap.error}');
        }

        final expenses =
            (snap.data?[0] as List<Map<String, dynamic>>?) ?? const [];
        final balances =
            (snap.data?[1] as List<Map<String, dynamic>>?) ?? const [];

        final totalGroup = expenses.fold<num>(
          0,
          (a, e) => a + ((e['total'] as num?) ?? 0),
        );

        // paid_by
        final youPaid = (uid == null)
            ? 0
            : expenses.fold<num>(0, (a, e) {
                final paidBy = e['paid_by']?.toString();
                final amount = (e['total'] as num?) ?? 0;
                return a + (paidBy == uid ? amount : 0);
              });

        // RPC: user_id
        final me = (uid == null)
            ? null
            : balances.cast<Map<String, dynamic>?>().firstWhere(
                  (r) => r != null && r['user_id']?.toString() == uid,
                  orElse: () => null,
                );

        final yourBalance = (me == null) ? 0 : ((me['balance'] as num?) ?? 0);

        // Suma de las deudas directas con cada uno (la resta es tu balance).
        final debts =
            (snap.data?[2] as List<Map<String, dynamic>>?) ?? const [];
        num sumDebts(String side) => debts
            .where((d) => uid != null && d[side]?.toString() == uid)
            .fold<num>(0, (a, d) => a + ((d['amount'] as num?) ?? 0));
        final teDeben = sumDebts('to_user');
        final tenesQuePoner = sumDebts('from_user');

        return PixelCard(
          title: 'Tu resumen',
          rivets: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                      child: PixelStatTile(
                          label: 'Total del grupo',
                          value: Fmt.money(totalGroup))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: PixelStatTile(
                          label: 'Vos pusiste', value: Fmt.money(youPaid))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: PixelStatTile(
                      label: 'Te deben',
                      value: Fmt.money(teDeben),
                      valueColor: teDeben > 0 ? _owedColor : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PixelStatTile(
                      label: 'Tenés que poner',
                      value: Fmt.money(tenesQuePoner),
                      valueColor: tenesQuePoner > 0 ? _owesColor : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              PixelStatTile(
                label: 'Tu balance',
                value: Fmt.money(yourBalance),
                valueColor: yourBalance > 0
                    ? _owedColor
                    : yourBalance < 0
                        ? _owesColor
                        : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// CARD 2: Balance por persona
class _BalancesByPersonCard extends StatelessWidget {
  final String groupId;

  /// [balances, deudas]
  final Future<List<dynamic>> dataFuture;

  /// Se llama después de registrar un pago, para recargar saldos.
  final VoidCallback onPaid;

  const _BalancesByPersonCard({
    required this.groupId,
    required this.dataFuture,
    required this.onPaid,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: dataFuture,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) {
          return const _StatusCard.loading('Cargando balances…');
        }

        if (snap.hasError) {
          return _StatusCard.error('Error balances: ${snap.error}');
        }

        final balances =
            (snap.data?[0] as List<Map<String, dynamic>>?) ?? const [];
        final debts =
            (snap.data?[1] as List<Map<String, dynamic>>?) ?? const [];

        // Mapa uid -> nombre (desde balances)
        final nameById = <String, String>{};
        final guestIds = <String>{};
        final formerIds = <String>{};
        for (final b in balances) {
          final uid = b['user_id']?.toString();
          if (uid == null) continue;
          nameById[uid] = (b['display_name'] ?? 'User').toString();
          if (b['is_guest'] == true) guestIds.add(uid);
          if (b['is_former'] == true) formerIds.add(uid);
        }

        // Para cada persona, armamos lista "debe a" y "le deben"
        final owesTo = <String, List<_DebtLine>>{};
        final owedBy = <String, List<_DebtLine>>{};

        for (final d in debts) {
          final from = d['from_user']?.toString();
          final to = d['to_user']?.toString();
          final amount = (d['amount'] as num?) ?? 0;
          if (from == null || to == null || amount <= 0) continue;

          final toName = nameById[to] ?? to;
          final fromName = nameById[from] ?? from;

          owesTo
              .putIfAbsent(from, () => [])
              .add(_DebtLine(userId: to, name: toName, amount: amount));
          owedBy
              .putIfAbsent(to, () => [])
              .add(_DebtLine(userId: from, name: fromName, amount: amount));
        }

        for (final k in owesTo.keys) {
          owesTo[k]!.sort((a, b) => b.amount.compareTo(a.amount));
        }
        for (final k in owedBy.keys) {
          owedBy[k]!.sort((a, b) => b.amount.compareTo(a.amount));
        }

        final debtTextStyle = PixelFonts.body(size: 20);

        return PixelCard(
          title: 'Balance por persona',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < balances.length; i++)
                Builder(builder: (context) {
                  final b = balances[i];
                  final uid = b['user_id']?.toString() ?? '';
                  final name = (b['display_name'] ?? 'User').toString();
                  final bal = (b['balance'] as num?) ?? 0;

                  // Puede deberle a unos y que otros le deban a la vez.
                  final sides = [
                    (
                      title: 'Debe a',
                      isOwing: true,
                      lines: owesTo[uid] ?? const <_DebtLine>[],
                      color: _owesColor,
                    ),
                    (
                      title: 'Le deben',
                      isOwing: false,
                      lines: owedBy[uid] ?? const <_DebtLine>[],
                      color: _owedColor,
                    ),
                  ];

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: guestIds.contains(uid)
                                    ? null
                                    : () => openUserProfile(context, uid),
                                child: Row(
                                  children: [
                                    _ParticipantIcon(
                                      id: uid,
                                      name: name,
                                      isGuest: guestIds.contains(uid),
                                      tappable: false,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                          guestIds.contains(uid)
                                              ? '$name (invitado)'
                                              : formerIds.contains(uid)
                                                  ? '$name (salió)'
                                                  : name,
                                          style: PixelFonts.body(size: 23)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              Fmt.money(bal),
                              style: PixelFonts.display(
                                size: 10,
                                color: bal >= 0 ? _owedColor : _owesColor,
                              ),
                            ),
                          ],
                        ),
                        for (final side in sides)
                          if (side.lines.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('${side.title}:',
                                style:
                                    debtTextStyle.copyWith(color: side.color)),
                            const SizedBox(height: 4),
                            ...side.lines.map((l) => Padding(
                                  padding: const EdgeInsets.only(
                                      left: 6, top: 3, bottom: 3),
                                  child: PixelSlot(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    child: PixelListTile(
                                      dense: true,
                                      title: l.name,
                                      onTap: () async {
                                        final isOwing = side.isOwing;
                                        final fromUser = isOwing
                                            ? uid
                                            : l.userId; // quien debe
                                        final toUser = isOwing
                                            ? l.userId
                                            : uid; // a quien le deben

                                        final paid =
                                            await showModalBottomSheet<bool>(
                                          context: context,
                                          showDragHandle: true,
                                          isScrollControlled: true,
                                          builder: (_) => _DebtExplainSheet(
                                            groupId: groupId,
                                            fromUser: fromUser,
                                            toUser: toUser,
                                            fromIsGuest:
                                                guestIds.contains(fromUser),
                                            toIsGuest:
                                                guestIds.contains(toUser),
                                            fromName:
                                                nameById[fromUser] ?? 'User',
                                            toName: nameById[toUser] ?? 'User',
                                            netAmount: l.amount,
                                          ),
                                        );
                                        if (paid == true) onPaid();
                                      },
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            Fmt.money(l.amount),
                                            style: PixelFonts.display(
                                                size: 9, color: side.color),
                                          ),
                                          const SizedBox(width: 8),
                                          PixelGlyph(PixelGlyphs.arrowRight,
                                              size: 10, color: side.color),
                                        ],
                                      ),
                                    ),
                                  ),
                                )),
                          ],
                        if (i < balances.length - 1) ...[
                          const SizedBox(height: 10),
                          const PixelDivider(),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class _DebtLine {
  final String userId;
  final String name;
  final num amount;
  _DebtLine({required this.userId, required this.name, required this.amount});
}

class _MembersChips extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> membersFuture;
  const _MembersChips({required this.membersFuture});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: membersFuture,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) {
          return const SizedBox.shrink();
        }
        if (snap.hasError) {
          return PixelNotice('Error miembros: ${snap.error}',
              kind: PixelNoticeKind.error);
        }
        final rows = snap.data ?? const [];

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: rows.map((r) {
            final profile = (r['profiles'] as Map?) ?? {};
            final name = (profile['display_name'] ?? 'User').toString();
            final memberId = (r['user_id'] ?? '').toString();
            final role = (r['role'] ?? 'member').toString();
            final owner = role == 'owner';
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => openUserProfile(context, memberId),
              child: PixelSlot(
                style: owner ? PixelStyle.gold : PixelStyle.parchment,
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UserHeadIcon(userId: memberId, name: name, size: 28),
                    const SizedBox(width: 6),
                    if (owner) ...[
                      const PixelGlyph(PixelGlyphs.crown,
                          size: 14, color: PixelColors.goldDark),
                      const SizedBox(width: 4),
                    ],
                    Text(name, style: PixelFonts.body(size: 20)),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _GuestChips extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> guestsFuture;
  final void Function(String guestId, String name) onTap;
  const _GuestChips({required this.guestsFuture, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: guestsFuture,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) return const SizedBox.shrink();
        if (snap.hasError) {
          return PixelNotice('Error invitados: ${snap.error}',
              kind: PixelNoticeKind.error);
        }
        final rows = snap.data ?? const [];
        if (rows.isEmpty) {
          return Text(
            'Gente que no usa la app: podés sumarla a los gastos igual.',
            style: PixelFonts.body(size: 19, color: PixelColors.inkMuted),
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: rows.map((r) {
            final id = (r['id'] ?? '').toString();
            final name = (r['name'] ?? 'Invitado').toString();
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(id, name),
              child: PixelSlot(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GuestIcon(name: name, size: 28),
                    const SizedBox(width: 6),
                    Text(name, style: PixelFonts.body(size: 20)),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _DebtExplainSheet extends StatefulWidget {
  final String groupId;
  final String fromUser;
  final String toUser;
  final bool fromIsGuest;
  final bool toIsGuest;
  final String fromName;
  final String toName;
  final num netAmount;

  const _DebtExplainSheet({
    required this.groupId,
    required this.fromUser,
    required this.toUser,
    required this.fromIsGuest,
    required this.toIsGuest,
    required this.fromName,
    required this.toName,
    required this.netAmount,
  });

  @override
  State<_DebtExplainSheet> createState() => _DebtExplainSheetState();
}

class _DebtExplainSheetState extends State<_DebtExplainSheet> {
  /// [gastos entre los dos, pagos y perdones entre los dos]
  late final Future<List<List<Map<String, dynamic>>>> _future;
  final _repo = BalancesRepo();
  bool _paying = false;

  bool get _iOwe =>
      !widget.fromIsGuest &&
      widget.fromUser == Supabase.instance.client.auth.currentUser?.id;

  /// Cualquier miembro del grupo puede marcar una deuda como saldada.
  bool get _canPay => widget.netAmount > 0;

  /// Registra un pago, o con [forgive] que el acreedor perdona la deuda.
  Future<void> _pay({bool forgive = false}) async {
    final debt = _iOwe
        ? 'Le debés ${Fmt.money(widget.netAmount)} a ${widget.toName}.'
        : '${widget.fromName} le debe ${Fmt.money(widget.netAmount)} '
            'a ${widget.toName}.';
    final amount = await showDialog<num>(
      context: context,
      builder: (_) => _PayDialog(
        title: forgive ? 'Perdonar deuda' : 'Saldar deuda',
        message: forgive
            ? '$debt Lo que perdones se descuenta de la deuda sin que haya '
                'un pago.'
            : debt,
        action: forgive ? 'Perdonar' : 'Saldar',
        max: widget.netAmount,
      ),
    );
    if (amount == null || !mounted) return;

    setState(() => _paying = true);
    try {
      await _repo.paySettlement(
        groupId: widget.groupId,
        from: Participant(widget.fromUser, isGuest: widget.fromIsGuest),
        to: Participant(widget.toUser, isGuest: widget.toIsGuest),
        amount: amount,
        forgiven: forgive,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(forgive
              ? '${widget.toName} le perdonó ${Fmt.money(amount)} '
                  'a ${widget.fromName}'
              : 'Pago de ${Fmt.money(amount)} de ${widget.fromName} '
                  'a ${widget.toName} registrado')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _paying = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No se pudo pagar: $e')));
    }
  }

  @override
  void initState() {
    super.initState();
    final repo = _repo;

    debugPrint(
        'PAIR DETAIL -> gid=${widget.groupId} a=${widget.fromUser} b=${widget.toUser}');

    _future = Future.wait([
      repo.getPairDebtDetail(
          groupId: widget.groupId, a: widget.fromUser, b: widget.toUser),
      _pairSettlements(),
    ]).timeout(const Duration(seconds: 12));
  }

  static String? _payer(Map<String, dynamic> r) =>
      (r['from_user'] ?? r['from_guest'])?.toString();
  static String? _payee(Map<String, dynamic> r) =>
      (r['to_user'] ?? r['to_guest'])?.toString();

  Future<List<Map<String, dynamic>>> _pairSettlements() async {
    final pair = {widget.fromUser, widget.toUser};
    final all = await _repo.listSettlements(widget.groupId);
    return all
        .where((r) => pair.contains(_payer(r)) && pair.contains(_payee(r)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(child: _detail()),
            if (_canPay) ...[
              const SizedBox(height: 12),
              PixelButton(
                glyph: PixelGlyphs.check,
                label: _paying
                    ? 'Pagando…'
                    : _iOwe
                        ? 'Pagar a ${widget.toName}'
                        : 'Marcar como saldado',
                style: PixelStyle.herb,
                expand: true,
                onPressed: _paying ? null : () => _pay(),
              ),
              const SizedBox(height: 8),
              PixelButton(
                glyph: PixelGlyphs.close,
                label: 'Perdonar deuda',
                style: PixelStyle.parchment,
                expand: true,
                onPressed: _paying ? null : () => _pay(forgive: true),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detail() {
    return FutureBuilder<List<List<Map<String, dynamic>>>>(
      future: _future,
      builder: (context, snap) {
        debugPrint(
            'PAIR SNAP state=${snap.connectionState} hasData=${snap.hasData} hasError=${snap.hasError}');

        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: PixelLoader(color: PixelColors.goldDark)),
          );
        }

        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('No pude cargar el detalle',
                    style: PixelFonts.title(size: 11)),
                const SizedBox(height: 10),
                PixelNotice(snap.error.toString(), kind: PixelNoticeKind.error),
                const SizedBox(height: 14),
                PixelButton(
                  label: 'Cerrar',
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          );
        }

        final rows = snap.data![0];
        final settlements = snap.data![1];

        if (rows.isEmpty && settlements.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Detalle', style: PixelFonts.title(size: 11)),
                const SizedBox(height: 10),
                const Text(
                    'No hay items entre estas dos personas (o quedó neteado en 0).'),
              ],
            ),
          );
        }

        final owes = <Map<String, dynamic>>[];
        final counter = <Map<String, dynamic>>[];

        for (final r in rows) {
          final fu = r['from_user']?.toString();
          final tu = r['to_user']?.toString();
          if (fu == widget.fromUser && tu == widget.toUser) {
            owes.add(r);
          } else if (fu == widget.toUser && tu == widget.fromUser) {
            counter.add(r);
          }
        }

        return ListView(
          shrinkWrap: true,
          children: [
            Text('Detalle de deuda', style: PixelFonts.title(size: 12)),
            const SizedBox(height: 8),
            Text(
              '${widget.fromName} a ${widget.toName}',
              style: PixelFonts.body(size: 23),
            ),
            const SizedBox(height: 14),

            // Monto protagonista
            Center(
              child: PixelSlot(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  children: [
                    Text(
                      Fmt.money(widget.netAmount),
                      style: PixelFonts.display(size: 18, color: _owesColor),
                    ),
                    const SizedBox(height: 6),
                    Text('Deuda neta',
                        style: PixelFonts.body(
                            size: 19, color: PixelColors.inkMuted)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            if (owes.isNotEmpty) ...[
              Text(
                  'Gastos donde ${widget.toName} pagó y ${widget.fromName} participó',
                  style:
                      PixelFonts.body(size: 20, color: PixelColors.inkMuted)),
              const SizedBox(height: 6),
              ...owes.map((r) => _DebtExpenseRow(
                    description: (r['description'] ?? 'Gasto').toString(),
                    date: (r['expense_date'] ?? '').toString(),
                    amount: (r['amount'] as num?) ?? 0,
                    color: _owesColor,
                  )),
            ],

            const SizedBox(height: 10),
            if (counter.isNotEmpty) ...[
              Text(
                  'Gastos donde ${widget.fromName} pagó y ${widget.toName} participó (compensa)',
                  style:
                      PixelFonts.body(size: 20, color: PixelColors.inkMuted)),
              const SizedBox(height: 6),
              ...counter.map((r) => _DebtExpenseRow(
                    description: (r['description'] ?? 'Gasto').toString(),
                    date: (r['expense_date'] ?? '').toString(),
                    amount: (r['amount'] as num?) ?? 0,
                    color: _owedColor,
                  )),
            ],

            if (settlements.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Pagos y perdones entre los dos',
                  style:
                      PixelFonts.body(size: 20, color: PixelColors.inkMuted)),
              const SizedBox(height: 6),
              ...settlements.map((r) {
                // Verde: baja esta deuda. Rojo: la sube (pago al revés).
                final reduces = _payer(r) == widget.fromUser;
                final from = reduces ? widget.fromName : widget.toName;
                final to = reduces ? widget.toName : widget.fromName;
                return _DebtExpenseRow(
                  description: r['kind'] == 'forgiven'
                      ? '$to le perdonó a $from'
                      : '$from le pagó a $to',
                  date: (r['date'] ?? '').toString(),
                  amount: (r['amount'] as num?) ?? 0,
                  color: reduces ? _owedColor : _owesColor,
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

/// Pide el monto a pagar (por defecto, toda la deuda; se permite parcial).
class _PayDialog extends StatefulWidget {
  final String title;
  final String message;
  final String action;
  final num max;
  const _PayDialog({
    required this.title,
    required this.message,
    required this.action,
    required this.max,
  });

  @override
  State<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<_PayDialog> {
  late final _ctrl = TextEditingController(text: widget.max.toStringAsFixed(2));
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final v = num.tryParse(_ctrl.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) {
      setState(() => _error = 'Ingresá un monto mayor a 0');
      return;
    }
    final amount = (v * 100).round() / 100;
    if (amount > widget.max + 0.001) {
      setState(() => _error = 'No puede superar ${Fmt.money(widget.max)}');
      return;
    }
    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            autofocus: true,
            style: PixelFonts.body(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Monto', errorText: _error),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}

class _DebtExpenseRow extends StatelessWidget {
  final String description;
  final String date;
  final num amount;
  final Color color;

  const _DebtExpenseRow({
    required this.description,
    required this.date,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: PixelSlot(
        style: PixelStyle.parchment.copyWith(border: 2, pixel: 2),
        child: PixelListTile(
          dense: true,
          title: description,
          subtitle: date,
          trailing: Text(
            Fmt.money(amount),
            style: PixelFonts.display(size: 9, color: color),
          ),
        ),
      ),
    );
  }
}

/// Cabeza del avatar (usuario, abre su perfil) o ícono de invitado.
class _ParticipantIcon extends StatelessWidget {
  const _ParticipantIcon({
    required this.id,
    required this.name,
    required this.isGuest,
    this.size = 32,
    this.tappable = true,
  });

  final String id;
  final String name;
  final bool isGuest;
  final double size;
  final bool tappable;

  @override
  Widget build(BuildContext context) {
    if (isGuest) return GuestIcon(name: name, size: size);
    final icon = UserHeadIcon(userId: id, name: name, size: size);
    if (!tappable) return icon;
    return GestureDetector(
      onTap: () => openUserProfile(context, id),
      child: icon,
    );
  }
}

/// Historial de pagos y deudas perdonadas; cada uno se puede deshacer.
class _SettlementsCard extends StatelessWidget {
  const _SettlementsCard({
    required this.settlementsFuture,
    required this.onUndo,
  });

  final Future<List<Map<String, dynamic>>> settlementsFuture;
  final void Function(String id, String label) onUndo;

  static String _name(Map<String, dynamic> r, String side) {
    final p = (r['${side}_p'] as Map?)?['display_name'];
    final g = (r['${side}_g'] as Map?)?['name'];
    return (p ?? g ?? 'Alguien').toString();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: settlementsFuture,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) return const SizedBox.shrink();
        if (snap.hasError) {
          return PixelNotice('Error pagos: ${snap.error}',
              kind: PixelNoticeKind.error);
        }
        final rows = snap.data ?? const [];
        if (rows.isEmpty) return const SizedBox.shrink();

        return PixelCard(
          title: 'Pagos y perdones',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in rows)
                Builder(builder: (context) {
                  final from = _name(r, 'from');
                  final to = _name(r, 'to');
                  final amount = (r['amount'] as num?) ?? 0;
                  final forgiven = r['kind'] == 'forgiven';
                  final label = forgiven
                      ? '$to le perdonó ${Fmt.money(amount)} a $from'
                      : '$from le pagó ${Fmt.money(amount)} a $to';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: PixelSlot(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      child: PixelListTile(
                        dense: true,
                        title: label,
                        subtitle: (r['date'] ?? '').toString(),
                        trailing: PixelIconButton(
                          tooltip: 'Deshacer',
                          glyph: PixelGlyphs.trash,
                          style: PixelStyle.danger,
                          size: 32,
                          onPressed: () =>
                              onUndo((r['id'] ?? '').toString(), label),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

/// Detalle de un gasto: sus ítems (si se cargó por ítems) y cuánto le toca
/// a cada uno.
class _ExpenseDetailBody extends StatefulWidget {
  const _ExpenseDetailBody({required this.expenseId});
  final String expenseId;

  @override
  State<_ExpenseDetailBody> createState() => _ExpenseDetailBodyState();
}

class _ExpenseDetailBodyState extends State<_ExpenseDetailBody> {
  late final Future<Map<String, dynamic>> _future =
      ExpensesRepo().getExpense(widget.expenseId);

  static String _name(Map m) => ((m['profiles'] as Map?)?['display_name'] ??
          (m['group_guests'] as Map?)?['name'] ??
          'Alguien')
      .toString();

  static Participant _who(Map m) {
    final g = m['guest_id'] as String?;
    return g != null
        ? Participant(g, isGuest: true)
        : Participant((m['user_id'] ?? '').toString());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: PixelLoader(color: PixelColors.goldDark)),
          );
        }
        if (snap.hasError) {
          return PixelNotice('No se pudo cargar el detalle: ${snap.error}',
              kind: PixelNoticeKind.error);
        }
        final e = snap.data!;
        final names = <Participant, String>{};
        final shares = <(String, num)>[];
        for (final raw in (e['expense_shares'] as List?) ?? const []) {
          final m = raw as Map;
          names[_who(m)] = _name(m);
          shares.add((_name(m), (m['share'] as num?) ?? 0));
        }
        final items = <ExpenseItem>[];
        for (final raw in (e['expense_items'] as List?) ?? const []) {
          final it = raw as Map;
          final assignees = <Participant>{};
          for (final a
              in (it['expense_item_participants'] as List?) ?? const []) {
            final am = a as Map;
            names[_who(am)] = _name(am);
            assignees.add(_who(am));
          }
          items.add(ExpenseItem(
            name: (it['name'] ?? '').toString(),
            quantity: (it['quantity'] as num?) ?? 1,
            total: (it['total'] as num?) ?? 0,
            forEveryone: it['for_everyone'] != false,
            assignees: assignees,
          ));
        }

        return ListView(
          shrinkWrap: true,
          children: [
            if (items.isNotEmpty) ...[
              Text('Ítems', style: PixelFonts.title(size: 10)),
              const SizedBox(height: 4),
              for (final it in items)
                ExpenseItemTile(item: it, nameOf: (p) => names[p] ?? 'Alguien'),
              const SizedBox(height: 10),
            ],
            Text('A cada uno le toca', style: PixelFonts.title(size: 10)),
            const SizedBox(height: 4),
            for (final (name, share) in shares)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(name, style: PixelFonts.body(size: 20))),
                    Text(Fmt.money(share), style: PixelFonts.display(size: 9)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
