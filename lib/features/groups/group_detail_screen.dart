import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'group_tasks_section.dart';
import 'package:bse/core/format.dart';
import 'package:bse/data/repos/balances_repo.dart';
import 'package:bse/data/repos/expenses_repo.dart';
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
  // Combinados una sola vez por recarga: si se crearan en build(), cada
  // setState (buscar, "Por persona", etc.) los recargaría y la lista
  // saltaría al principio.
  late Future<List<dynamic>> _summaryF;
  late Future<List<dynamic>> _balancesDebtsF;

  // Personas desplegadas en "Por persona" (para la flecha arriba/abajo).
  final Set<String> _expandedPersons = {};
  String? _groupName;

  // filtros / agrupación de gastos
  bool groupByPerson = false;
  String query = '';

  @override
  void initState() {
    super.initState();
    _refresh();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final name = await groupsRepo.getGroupName(widget.groupId);
      if (!mounted || name == null) return;
      setState(() => _groupName = name);
    } catch (_) {
      // Si falla, queda el título genérico.
    }
  }

  void _refresh() {
    _expensesF = expensesRepo.listExpenses(widget.groupId);
    _balancesF = balancesRepo.getGroupBalances(widget.groupId);
    _membersF = groupsRepo.listMembers(widget.groupId);
    _summaryF = Future.wait([_expensesF, _balancesF]);
    _balancesDebtsF =
        Future.wait([_balancesF, balancesRepo.getGroupDebts(widget.groupId)]);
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
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
        children: [
          GroupTasksSection(
            groupId: widget.groupId,
            membersFuture: _membersF,
          ),
          const SizedBox(height: 18),

          _YourSummaryCard(dataFuture: _summaryF),
          const SizedBox(height: 14),

          _BalancesByPersonCard(
            groupId: widget.groupId,
            dataFuture: _balancesDebtsF,
          ),

          const SizedBox(height: 14),
          PixelSectionTitle(
            'Miembros',
            trailing: PixelButton(
              glyph: PixelGlyphs.personAdd,
              label: 'Agregar',
              style: PixelStyle.parchment,
              textSize: 8,
              depth: 3,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onPressed: () =>
                  context.push('/groups/${widget.groupId}/members/add'),
            ),
          ),
          _MembersChips(membersFuture: _membersF),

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
                onPressed: () => setState(() => groupByPerson = !groupByPerson),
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
                final who = (e['profiles'] as Map?)?['display_name'];
                return (who ?? 'Alguien').toString();
              }

              bool matchesFilters(Map<String, dynamic> e) {
                if (query.isEmpty) return true;
                final desc = (e['description'] ?? '').toString().toLowerCase();
                final who = payerName(e).toLowerCase();
                return desc.contains(query) || who.contains(query);
              }

              final filtered = items.where(matchesFilters).toList();

              if (filtered.isEmpty) {
                return const PixelNotice('No hay resultados con esos filtros');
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
                        leading: GestureDetector(
                          onTap: () => openUserProfile(
                              context, (e['paid_by'] ?? '').toString()),
                          child: UserHeadIcon(
                            userId: (e['paid_by'] ?? '').toString(),
                            name: who,
                            size: 36,
                          ),
                        ),
                        title: (e['description'] ?? 'Gasto').toString(),
                        subtitle: 'Pagó: $who',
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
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
                      leading: UserHeadIcon(
                        userId: (list.first['paid_by'] ?? '').toString(),
                        name: person,
                        size: 32,
                      ),
                      title: Text(person, style: PixelFonts.body(size: 23)),
                      subtitle: Text(
                        '${list.length} gasto(s) • Total: ${Fmt.money(totalPerson)}',
                        style: PixelFonts.body(
                            size: 19, color: PixelColors.inkMuted),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      children: list.map((e) {
                        return PixelListTile(
                          dense: true,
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
  /// [gastos, balances]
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

        // balance positivo = a favor (te deben)
        final teDeben = yourBalance > 0 ? yourBalance : 0;
        final tenesQuePoner = yourBalance < 0 ? yourBalance.abs() : 0;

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

  const _BalancesByPersonCard({
    required this.groupId,
    required this.dataFuture,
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
        for (final b in balances) {
          final uid = b['user_id']?.toString();
          if (uid == null) continue;
          nameById[uid] = (b['display_name'] ?? 'User').toString();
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

                  final lines = bal < 0
                      ? (owesTo[uid] ?? const [])
                      : (owedBy[uid] ?? const []);
                  final title = bal < 0 ? 'Debe a' : 'Le deben';
                  final lineColor = bal < 0 ? _owesColor : _owedColor;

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
                                onTap: () => openUserProfile(context, uid),
                                child: Row(
                                  children: [
                                    UserHeadIcon(
                                        userId: uid, name: name, size: 32),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(name,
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
                        if (bal != 0) ...[
                          const SizedBox(height: 4),
                          if (lines.isEmpty)
                            Text('$title: —',
                                style: debtTextStyle.copyWith(
                                    color: PixelColors.inkMuted))
                          else ...[
                            Text('$title:',
                                style:
                                    debtTextStyle.copyWith(color: lineColor)),
                            const SizedBox(height: 4),
                            ...lines.map((l) => Padding(
                                  padding: const EdgeInsets.only(
                                      left: 6, top: 3, bottom: 3),
                                  child: PixelSlot(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    child: PixelListTile(
                                      dense: true,
                                      title: l.name,
                                      onTap: () {
                                        final isOwing =
                                            bal < 0; // esta persona "debe"
                                        final fromUser = isOwing
                                            ? uid
                                            : l.userId; // quien debe
                                        final toUser = isOwing
                                            ? l.userId
                                            : uid; // a quien le deben

                                        showModalBottomSheet(
                                          context: context,
                                          showDragHandle: true,
                                          isScrollControlled: true,
                                          builder: (_) => _DebtExplainSheet(
                                            groupId: groupId,
                                            fromUser: fromUser,
                                            toUser: toUser,
                                            fromName:
                                                nameById[fromUser] ?? 'User',
                                            toName: nameById[toUser] ?? 'User',
                                            netAmount: l.amount,
                                          ),
                                        );
                                      },
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            Fmt.money(l.amount),
                                            style: PixelFonts.display(
                                                size: 9, color: lineColor),
                                          ),
                                          const SizedBox(width: 8),
                                          PixelGlyph(PixelGlyphs.arrowRight,
                                              size: 10, color: lineColor),
                                        ],
                                      ),
                                    ),
                                  ),
                                )),
                          ],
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

class _DebtExplainSheet extends StatefulWidget {
  final String groupId;
  final String fromUser;
  final String toUser;
  final String fromName;
  final String toName;
  final num netAmount;

  const _DebtExplainSheet({
    required this.groupId,
    required this.fromUser,
    required this.toUser,
    required this.fromName,
    required this.toName,
    required this.netAmount,
  });

  @override
  State<_DebtExplainSheet> createState() => _DebtExplainSheetState();
}

class _DebtExplainSheetState extends State<_DebtExplainSheet> {
  late final Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    final repo = BalancesRepo();

    debugPrint(
        'PAIR DETAIL -> gid=${widget.groupId} a=${widget.fromUser} b=${widget.toUser}');

    _future = repo
        .getPairDebtDetail(
            groupId: widget.groupId, a: widget.fromUser, b: widget.toUser)
        .timeout(const Duration(seconds: 12));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: FutureBuilder<List<Map<String, dynamic>>>(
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
                    PixelNotice(snap.error.toString(),
                        kind: PixelNoticeKind.error),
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

            final rows = snap.data ?? const <Map<String, dynamic>>[];

            if (rows.isEmpty) {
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    child: Column(
                      children: [
                        Text(
                          Fmt.money(widget.netAmount),
                          style:
                              PixelFonts.display(size: 18, color: _owesColor),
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
                      style: PixelFonts.body(
                          size: 20, color: PixelColors.inkMuted)),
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
                      style: PixelFonts.body(
                          size: 20, color: PixelColors.inkMuted)),
                  const SizedBox(height: 6),
                  ...counter.map((r) => _DebtExpenseRow(
                        description: (r['description'] ?? 'Gasto').toString(),
                        date: (r['expense_date'] ?? '').toString(),
                        amount: (r['amount'] as num?) ?? 0,
                        color: _owedColor,
                      )),
                ],
              ],
            );
          },
        ),
      ),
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
