import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:bse/core/format.dart';
import 'package:bse/core/supabase.dart';
import 'package:bse/data/repos/expenses_repo.dart';
import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

enum SplitPreset { all, meOnly, some }

class CreateExpenseScreen extends StatefulWidget {
  final String groupId;
  const CreateExpenseScreen({super.key, required this.groupId});

  @override
  State<CreateExpenseScreen> createState() => _CreateExpenseScreenState();
}

class _CreateExpenseScreenState extends State<CreateExpenseScreen> {
  final expensesRepo = ExpensesRepo();
  final groupsRepo = GroupsRepo();

  final _desc = TextEditingController();
  final _total = TextEditingController(text: '0');
  DateTime _date = DateTime.now();
  String _currency = 'UYU';

  bool _equalSplit = true;
  bool _loading = false;
  String? _error;

  List<_Member> _members = [];
  String? _paidBy;

  // ✅ NUEVO: preset amigable
  SplitPreset _preset = SplitPreset.all;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _desc.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    final rows = await groupsRepo.listMembers(widget.groupId);
    final mems = rows.map((r) {
      final uid = r['user_id'] as String;
      final name =
          ((r['profiles'] as Map?)?['display_name'] ?? 'User').toString();
      return _Member(userId: uid, name: name);
    }).toList();

    setState(() {
      _members = mems;
      _paidBy ??=
          AppSupabase.uid ?? (mems.isNotEmpty ? mems.first.userId : null);

      for (final m in _members) {
        m.included = true; // por defecto todos incluidos
        m.customShare = 0;
      }
    });

    _applyPreset(_preset, recalc: true);
  }

  num _parseTotal() {
    final t = _total.text.trim().replaceAll(',', '.');
    return num.tryParse(t) ?? 0;
  }

  _Member? _me() {
    final uid = AppSupabase.uid;
    if (uid == null) return null;
    try {
      return _members.firstWhere((m) => m.userId == uid);
    } catch (_) {
      return null;
    }
  }

  List<_Member> _includedMembers() =>
      _members.where((m) => m.included).toList();

  void _recalcEqual() {
    if (!_equalSplit) return;
    final total = _parseTotal();
    final included = _includedMembers();
    if (included.isEmpty) return;

    // reparto simple (si querés, luego le metemos redondeo fino)
    final per = total / included.length;
    for (final m in _members) {
      m.customShare = m.included ? per : 0;
    }
    setState(() {});
  }

  num _sumShares() {
    return _members.fold<num>(
        0, (a, m) => a + (m.included ? m.customShare : 0));
  }

  void _selectAll() {
    setState(() {
      for (final m in _members) {
        m.included = true;
      }
      _preset = SplitPreset.all;
    });
    if (_equalSplit) _recalcEqual();
  }

  void _selectNone() {
    setState(() {
      for (final m in _members) {
        m.included = false;
        m.customShare = 0;
      }
      _preset = SplitPreset.some;
    });
    if (_equalSplit) setState(() {});
  }

  void _selectMeOnly() {
    final me = _me();
    if (me == null) return;

    setState(() {
      for (final m in _members) {
        m.included = false;
        m.customShare = 0;
      }
      me.included = true;
      _preset = SplitPreset.meOnly;
      _equalSplit = true; // para que el share sea automático y simple
    });

    // si solo soy yo: mi share = total
    final total = _parseTotal();
    setState(() {
      me.customShare = total;
    });
  }

  void _applyPreset(SplitPreset p, {bool recalc = false}) {
    setState(() => _preset = p);

    switch (p) {
      case SplitPreset.all:
        _selectAll();
        break;
      case SplitPreset.meOnly:
        _selectMeOnly();
        break;
      case SplitPreset.some:
        // no tocamos selección (deja al usuario elegir)
        // pero si estaba "all" y pasa a "some" no cambiamos nada
        break;
    }

    if (recalc && _equalSplit) _recalcEqual();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final desc = _desc.text.trim();
    final total = _parseTotal();
    final paidBy = _paidBy;

    if (desc.isEmpty) {
      setState(() => _error = 'Poné una descripción');
      return;
    }
    if (paidBy == null) {
      setState(() => _error = 'Seleccioná quién pagó');
      return;
    }
    if (total <= 0) {
      setState(() => _error = 'Total debe ser > 0');
      return;
    }

    final included = _includedMembers();
    if (included.isEmpty) {
      setState(() => _error = 'Incluí al menos 1 participante');
      return;
    }

    // Si es "solo yo", aseguramos share exacto = total
    if (_preset == SplitPreset.meOnly) {
      final me = _me();
      if (me != null) {
        for (final m in _members) {
          m.customShare = (m.userId == me.userId && m.included) ? total : 0;
        }
      }
    }

    final sum = _sumShares();
    final diff = (sum - total).abs();
    if (diff > 0.01) {
      setState(() => _error =
          'La suma (${Fmt.money(sum)}) no coincide con el total (${Fmt.money(total)})');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final shares = <String, num>{};
      for (final m in included) {
        shares[m.userId] = m.customShare;
      }

      await expensesRepo.createExpense(
        groupId: widget.groupId,
        description: desc,
        paidBy: paidBy,
        currency: _currency,
        total: total,
        expenseDate: _date,
        sharesByUser: shares,
      );

      if (mounted) context.pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _parseTotal();
    final sumShares = _sumShares();
    final included = _includedMembers();
    final paidByName = _members
        .where((m) => m.userId == _paidBy)
        .map((m) => m.name)
        .cast<String?>()
        .firstWhere((x) => x != null, orElse: () => null);

    final me = _me();
    final iAmIncluded = me?.included == true;

    num perHead = 0;
    if (_equalSplit && included.isNotEmpty) {
      perHead = total / included.length;
    }

    String presetLabel(SplitPreset p) {
      switch (p) {
        case SplitPreset.all:
          return 'Entre todos';
        case SplitPreset.meOnly:
          return 'Solo yo';
        case SplitPreset.some:
          return 'Solo algunos';
      }
    }

    return PixelScaffold(
      title: 'Nuevo gasto',
      bottomBar: _members.isEmpty
          ? null
          : PixelButton(
              label: 'Guardar',
              glyph: PixelGlyphs.save,
              expand: true,
              loading: _loading,
              onPressed: _loading ? null : _save,
            ),
      body: _members.isEmpty
          ? const PixelLoadingView(label: 'Cargando miembros…')
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
              children: [
                PixelCard(
                  title: 'Datos del gasto',
                  rivets: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _desc,
                        style: PixelFonts.body(),
                        decoration:
                            const InputDecoration(labelText: 'Descripción'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _total,
                        style: PixelFonts.body(),
                        decoration: const InputDecoration(labelText: 'Total'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) {
                          if (_preset == SplitPreset.meOnly) {
                            // si es "solo yo", mi share = total
                            final me = _me();
                            if (me != null) {
                              setState(() {
                                for (final m in _members) {
                                  m.customShare = 0;
                                }
                                me.customShare = _parseTotal();
                              });
                            }
                            return;
                          }
                          _equalSplit ? _recalcEqual() : setState(() {});
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              icon: const PixelGlyph(PixelGlyphs.chevronDown,
                                  size: 12),
                              value: _currency,
                              style: PixelFonts.body(),
                              items: const [
                                DropdownMenuItem(
                                    value: 'UYU', child: Text('UYU')),
                                DropdownMenuItem(
                                    value: 'USD', child: Text('USD')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _currency = v ?? 'UYU'),
                              decoration:
                                  const InputDecoration(labelText: 'Moneda'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PixelButton(
                              glyph: PixelGlyphs.calendar,
                              label:
                                  '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                              style: PixelStyle.parchment,
                              textSize: 8,
                              depth: 3,
                              expand: true,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 16),
                              onPressed: _pickDate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        icon:
                            const PixelGlyph(PixelGlyphs.chevronDown, size: 12),
                        value: _paidBy,
                        style: PixelFonts.body(),
                        decoration: const InputDecoration(labelText: 'Pagó'),
                        items: _members
                            .map((m) => DropdownMenuItem(
                                value: m.userId, child: Text(m.name)))
                            .toList(),
                        onChanged: (v) => setState(() => _paidBy = v),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                const PixelSectionTitle('¿A quiénes afecta?'),
                PixelSegmented<SplitPreset>(
                  options: [
                    for (final p in SplitPreset.values) (p, presetLabel(p))
                  ],
                  selected: _preset,
                  onChanged: (p) => _applyPreset(p, recalc: true),
                ),

                const SizedBox(height: 14),

                // Split igual/custom (si es "solo yo", queda igual y bloqueado)
                PixelCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Split igual',
                                style: PixelFonts.title(size: 10)),
                            const SizedBox(height: 4),
                            Text(
                              _preset == SplitPreset.meOnly
                                  ? 'Este gasto queda solo para vos'
                                  : (_equalSplit
                                      ? 'Divide el total entre participantes'
                                      : 'Editá montos por persona'),
                              style: PixelFonts.body(
                                  size: 19, color: PixelColors.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      PixelSegmented<bool>(
                        expand: false,
                        options: const [(true, 'Sí'), (false, 'No')],
                        selected: _equalSplit,
                        onChanged: (_preset == SplitPreset.meOnly)
                            ? null
                            : (v) {
                                setState(() => _equalSplit = v);
                                if (v) _recalcEqual();
                              },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                const PixelSectionTitle('Participantes'),

                ..._members.map(
                  (m) => PixelCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                    style:
                        m.included ? PixelStyle.parchment : PixelStyle.disabled,
                    child: Row(
                      children: [
                        Checkbox(
                          value: m.included,
                          onChanged: (v) {
                            setState(() => m.included = v ?? false);

                            // si cambiás manualmente, pasamos a "solo algunos"
                            if (_preset != SplitPreset.some) {
                              setState(() => _preset = SplitPreset.some);
                            }

                            if (_equalSplit) _recalcEqual();
                          },
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => openUserProfile(context, m.userId),
                          child: UserHeadIcon(
                              userId: m.userId, name: m.name, size: 32),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(m.name, style: PixelFonts.body(size: 23)),
                              if (!_equalSplit) ...[
                                const SizedBox(height: 4),
                                TextField(
                                  style: PixelFonts.body(size: 20),
                                  decoration: const InputDecoration(
                                      labelText: 'Monto', isDense: true),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  enabled: m.included,
                                  onChanged: (val) {
                                    final parsed = num.tryParse(
                                            val.replaceAll(',', '.')) ??
                                        0;
                                    setState(() => m.customShare = parsed);
                                  },
                                ),
                              ] else
                                Text(
                                  m.included
                                      ? 'Share: ${Fmt.money(m.customShare)}'
                                      : 'No participa',
                                  style: PixelFonts.body(
                                      size: 19, color: PixelColors.inkMuted),
                                ),
                            ],
                          ),
                        ),
                        if (!_equalSplit && m.included) ...[
                          const SizedBox(width: 8),
                          Text(Fmt.money(m.customShare),
                              style: PixelFonts.display(size: 9)),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                PixelCard(
                  title: 'Resumen',
                  style: PixelStyle.wood,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total: ${Fmt.money(total)}'),
                      Text('Pagó: ${paidByName ?? '—'}'),
                      Text('Participan: ${included.length}'),
                      if (_equalSplit && included.isNotEmpty)
                        Text('A cada uno le toca: ${Fmt.money(perHead)}'),
                      const SizedBox(height: 8),
                      Text('Suma shares: ${Fmt.money(sumShares)}'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          PixelGlyph(
                            iAmIncluded ? PixelGlyphs.check : PixelGlyphs.info,
                            size: 14,
                            color: iAmIncluded
                                ? PixelColors.herbLight
                                : PixelColors.parchmentDark,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              iAmIncluded
                                  ? 'Este gasto te afecta'
                                  : 'Este gasto no te afecta',
                              style: PixelFonts.body(
                                  size: 19, color: PixelColors.parchmentDark),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (_error != null)
                  PixelNotice(
                    _error!,
                    kind: PixelNoticeKind.error,
                    margin: const EdgeInsets.only(top: 14),
                  ),
              ],
            ),
    );
  }
}

class _Member {
  final String userId;
  final String name;
  bool included = true;
  num customShare = 0;

  _Member({required this.userId, required this.name});
}
