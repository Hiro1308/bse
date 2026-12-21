import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:bse/core/format.dart';
import 'package:bse/core/supabase.dart';
import 'package:bse/data/repos/expenses_repo.dart';
import 'package:bse/data/repos/groups_repo.dart';
import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/expenses/expense_items.dart';
import 'package:bse/features/groups/guests.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

enum SplitPreset { all, meOnly, some }

class CreateExpenseScreen extends StatefulWidget {
  final String groupId;

  /// Si viene, la pantalla edita ese gasto en vez de crear uno nuevo.
  final String? expenseId;

  const CreateExpenseScreen({super.key, required this.groupId, this.expenseId});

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
  Participant? _paidBy;

  // ✅ NUEVO: preset amigable
  SplitPreset _preset = SplitPreset.all;

  bool get _editing => widget.expenseId != null;

  /// true: el gasto se carga por ítems y el total / reparto salen de ellos.
  bool _byItems = false;
  final List<ExpenseItem> _items = [];

  /// Personas a las que se les puede asignar un ítem ("Todos" = todas
  /// ellas): miembros actuales e invitados, no quienes ya salieron.
  List<ItemPerson> get _itemPeople => [
        for (final m in _members)
          if (!m.isFormer)
            ItemPerson(
                m.participant, m.isGuest ? '${m.name} (invitado)' : m.name),
      ];

  List<Participant> get _everyone =>
      [for (final p in _itemPeople) p.participant];

  num get _itemsTotal =>
      _items.fold<int>(0, (a, i) => a + (i.total * 100).round()) / 100;

  Map<Participant, num> get _itemShares => sharesFromItems(_items, _everyone);

  String _nameOf(Participant p) {
    for (final m in _members) {
      if (m.participant == p) return m.name;
    }
    return '?';
  }

  void _syncItemsTotal() => _total.text = numText(_itemsTotal);

  Future<void> _editItem([int? index]) async {
    final result = await showItemEditor(
      context,
      item: index == null ? null : _items[index].copy(),
      people: _itemPeople,
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.deleted && index != null) {
        _items.removeAt(index);
      } else if (result.item != null) {
        if (index == null) {
          _items.add(result.item!);
        } else {
          _items[index] = result.item!;
        }
      }
      _syncItemsTotal();
    });
  }

  void _setByItems(bool byItems) {
    if (byItems == _byItems) return;
    setState(() {
      _byItems = byItems;
      if (byItems) _syncItemsTotal();
    });
    if (!byItems && _equalSplit) _recalcEqual();
  }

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
    final results = await Future.wait([
      groupsRepo.listMembers(widget.groupId),
      groupsRepo.listGuests(widget.groupId),
    ]);
    if (_editing) {
      try {
        final expense = await expensesRepo.getExpense(widget.expenseId!);
        if (!mounted) return;
        _fillFromExpense(results[0], results[1], expense);
      } catch (e) {
        if (mounted) setState(() => _error = 'No se pudo cargar el gasto: $e');
      }
      return;
    }
    final mems = [
      ...results[0].map((r) {
        final uid = r['user_id'] as String;
        final name =
            ((r['profiles'] as Map?)?['display_name'] ?? 'User').toString();
        return _Member(userId: uid, name: name);
      }),
      ...results[1].map((r) => _Member(
            userId: r['id'] as String,
            name: (r['name'] ?? 'Invitado').toString(),
            isGuest: true,
          )),
    ];
    if (!mounted) return;

    setState(() {
      _members = mems;
      final uid = AppSupabase.uid;
      _paidBy ??= uid != null
          ? Participant(uid)
          : (mems.isNotEmpty ? mems.first.participant : null);

      for (final m in _members) {
        m.included = true; // por defecto todos incluidos
        m.customShare = 0;
      }
    });

    _applyPreset(_preset, recalc: true);
  }

  static String _numText(num v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  /// Modo edición: miembros + invitados + quienes ya salieron pero estaban
  /// en el gasto, con el reparto guardado.
  void _fillFromExpense(
    List<Map<String, dynamic>> memberRows,
    List<Map<String, dynamic>> guestRows,
    Map<String, dynamic> e,
  ) {
    final mems = <_Member>[
      for (final r in memberRows)
        _Member(
          userId: r['user_id'] as String,
          name: ((r['profiles'] as Map?)?['display_name'] ?? 'User').toString(),
        ),
      for (final r in guestRows)
        _Member(
          userId: r['id'] as String,
          name: (r['name'] ?? 'Invitado').toString(),
          isGuest: true,
        ),
    ];
    _Member find(Participant p, String fallbackName) {
      for (final m in mems) {
        if (m.participant == p) return m;
      }
      // Ya no está en el grupo: lo agregamos para no perder su parte.
      final m = _Member(
          userId: p.id, name: fallbackName, isGuest: p.isGuest, isFormer: true);
      mems.add(m);
      return m;
    }

    for (final m in mems) {
      m.included = false;
      m.customShare = 0;
    }
    final shares = (e['expense_shares'] as List?) ?? const [];
    for (final raw in shares) {
      final s = raw as Map;
      final guestId = s['guest_id'] as String?;
      final p = guestId != null
          ? Participant(guestId, isGuest: true)
          : Participant(s['user_id'] as String);
      final name = ((s['profiles'] as Map?)?['display_name'] ??
              (s['group_guests'] as Map?)?['name'] ??
              'Ex miembro')
          .toString();
      final m = find(p, name);
      m.included = true;
      m.customShare = (s['share'] as num?) ?? 0;
    }

    final payerGuest = e['paid_by_guest'] as String?;
    final payer = payerGuest != null
        ? Participant(payerGuest, isGuest: true)
        : Participant(e['paid_by'] as String);
    find(
        payer,
        ((e['payer'] as Map?)?['display_name'] ??
                (e['payer_guest'] as Map?)?['name'] ??
                'Ex miembro')
            .toString());

    final items = <ExpenseItem>[];
    for (final raw in (e['expense_items'] as List?) ?? const []) {
      final it = raw as Map;
      final assignees = <Participant>{};
      for (final a in (it['expense_item_participants'] as List?) ?? const []) {
        final am = a as Map;
        final guestId = am['guest_id'] as String?;
        final ap = guestId != null
            ? Participant(guestId, isGuest: true)
            : Participant(am['user_id'] as String);
        find(
            ap,
            ((am['profiles'] as Map?)?['display_name'] ??
                    (am['group_guests'] as Map?)?['name'] ??
                    'Ex miembro')
                .toString());
        assignees.add(ap);
      }
      items.add(ExpenseItem(
        name: (it['name'] ?? '').toString(),
        quantity: (it['quantity'] as num?) ?? 1,
        total: (it['total'] as num?) ?? 0,
        forEveryone: it['for_everyone'] != false,
        assignees: assignees,
      ));
    }

    final included = mems.where((m) => m.included).toList();
    final first = included.isEmpty ? 0 : included.first.customShare;
    final equal = included.every((m) => (m.customShare - first).abs() <= 0.011);
    final me = AppSupabase.uid;

    setState(() {
      _members = mems;
      _paidBy = payer;
      _desc.text = (e['description'] ?? '').toString();
      _total.text = _numText((e['total'] as num?) ?? 0);
      _currency = (e['currency'] ?? 'UYU').toString();
      _date = DateTime.tryParse((e['expense_date'] ?? '').toString()) ??
          DateTime.now();
      _equalSplit = equal;
      _byItems = items.isNotEmpty;
      _items
        ..clear()
        ..addAll(items);
      _preset = included.length == mems.length
          ? SplitPreset.all
          : (included.length == 1 &&
                  !included.first.isGuest &&
                  included.first.userId == me)
              ? SplitPreset.meOnly
              : SplitPreset.some;
    });
  }

  num _parseTotal() {
    final t = _total.text.trim().replaceAll(',', '.');
    return num.tryParse(t) ?? 0;
  }

  _Member? _me() {
    final uid = AppSupabase.uid;
    if (uid == null) return null;
    try {
      return _members.firstWhere((m) => !m.isGuest && m.userId == uid);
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

  /// Crea un invitado en el grupo y lo suma como participante.
  Future<void> _addGuest() async {
    final name = await askGuestName(context);
    if (name == null || !mounted) return;
    try {
      final id = await groupsRepo.addGuest(widget.groupId, name);
      if (!mounted) return;
      setState(() {
        _members.add(_Member(userId: id, name: name, isGuest: true));
        if (_preset != SplitPreset.some) _preset = SplitPreset.some;
      });
      if (_equalSplit) _recalcEqual();
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo agregar: $e');
    }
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
    if (_byItems) {
      await _saveItems(desc, paidBy);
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
          m.customShare = (identical(m, me) && m.included) ? total : 0;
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
      final shares = <Participant, num>{};
      for (final m in included) {
        shares[m.participant] = m.customShare;
      }

      await expensesRepo.saveExpense(
        expenseId: widget.expenseId,
        groupId: widget.groupId,
        description: desc,
        paidBy: paidBy,
        currency: _currency,
        total: total,
        expenseDate: _date,
        shares: shares,
      );

      if (mounted) context.pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Guardar en modo ítems: total y reparto salen de los ítems.
  Future<void> _saveItems(String desc, Participant paidBy) async {
    if (_items.isEmpty) {
      setState(() => _error = 'Agregá al menos un ítem');
      return;
    }
    final total = _itemsTotal;
    if (total <= 0) {
      setState(() => _error = 'El total de los ítems tiene que ser > 0');
      return;
    }
    final shares = _itemShares;
    if (shares.isEmpty) {
      setState(() => _error = 'Asigná los ítems a alguien');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await expensesRepo.saveExpense(
        expenseId: widget.expenseId,
        groupId: widget.groupId,
        description: desc,
        paidBy: paidBy,
        currency: _currency,
        total: total,
        expenseDate: _date,
        shares: shares,
        items: _items,
      );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Sección de ítems + reparto que sale de ellos (modo "Por ítems").
  List<Widget> _itemsSection() {
    final shares = _itemShares;
    return [
      PixelSectionTitle(
        'Ítems',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelButton(
              glyph: PixelGlyphs.plus,
              label: 'Invitado',
              style: PixelStyle.parchment,
              textSize: 8,
              depth: 3,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onPressed: _loading ? null : _addGuest,
            ),
            const SizedBox(width: 6),
            PixelButton(
              glyph: PixelGlyphs.plus,
              label: 'Ítem',
              textSize: 8,
              depth: 3,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onPressed: _loading ? null : () => _editItem(),
            ),
          ],
        ),
      ),
      if (_items.isEmpty)
        const PixelNotice('Agregá lo que se compró: ej. "Coca Zero" x2, '
            'y a quién le toca cada cosa.')
      else
        for (var i = 0; i < _items.length; i++)
          ExpenseItemTile(
            item: _items[i],
            nameOf: _nameOf,
            onTap: () => _editItem(i),
          ),
      const SizedBox(height: 14),
      PixelCard(
        title: 'Reparto',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (shares.isEmpty)
              Text('Todavía no hay nada para repartir',
                  style: PixelFonts.body(size: 19, color: PixelColors.inkMuted))
            else
              for (final m in _members)
                if (shares[m.participant] != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        m.isGuest
                            ? GuestIcon(name: m.name, size: 28)
                            : UserHeadIcon(
                                userId: m.userId, name: m.name, size: 28),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                              m.isGuest ? '${m.name} (invitado)' : m.name,
                              style: PixelFonts.body(size: 21)),
                        ),
                        Text(Fmt.money(shares[m.participant]!),
                            style: PixelFonts.display(size: 9)),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final total = _parseTotal();
    final sumShares = _sumShares();
    final included = _includedMembers();
    final paidByName = _members
        .where((m) => m.participant == _paidBy)
        .map((m) => m.name)
        .cast<String?>()
        .firstWhere((x) => x != null, orElse: () => null);

    final me = _me();
    final iAmIncluded = _byItems
        ? (me != null && _itemShares.containsKey(me.participant))
        : me?.included == true;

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
      title: _editing ? 'Editar gasto' : 'Nuevo gasto',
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
          ? (_error != null
              ? Center(
                  child: PixelNotice(_error!,
                      kind: PixelNoticeKind.error,
                      margin: const EdgeInsets.all(16)))
              : const PixelLoadingView(label: 'Cargando miembros…'))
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
                        readOnly: _byItems,
                        style: PixelFonts.body(),
                        decoration: InputDecoration(
                            labelText: _byItems
                                ? 'Total (suma de los ítems)'
                                : 'Total'),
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
                      DropdownButtonFormField<Participant>(
                        icon:
                            const PixelGlyph(PixelGlyphs.chevronDown, size: 12),
                        value: _paidBy,
                        style: PixelFonts.body(),
                        decoration: const InputDecoration(labelText: 'Pagó'),
                        items: _members
                            .map((m) => DropdownMenuItem(
                                value: m.participant,
                                child: Text(m.isGuest
                                    ? '${m.name} (invitado)'
                                    : m.name)))
                            .toList(),
                        onChanged: (v) => setState(() => _paidBy = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const PixelSectionTitle('¿Cómo lo cargás?'),
                PixelSegmented<bool>(
                  options: const [(false, 'Total'), (true, 'Por ítems')],
                  selected: _byItems,
                  onChanged: _setByItems,
                ),
                if (_byItems) ...[
                  const SizedBox(height: 18),
                  ..._itemsSection(),
                ] else ...[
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
                  PixelSectionTitle(
                    'Participantes',
                    trailing: PixelButton(
                      glyph: PixelGlyphs.plus,
                      label: 'Invitado',
                      style: PixelStyle.parchment,
                      textSize: 8,
                      depth: 3,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      onPressed: _loading ? null : _addGuest,
                    ),
                  ),

                  ..._members.map(
                    (m) => PixelCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                      style: m.included
                          ? PixelStyle.parchment
                          : PixelStyle.disabled,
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
                          m.isGuest
                              ? GuestIcon(name: m.name, size: 32)
                              : GestureDetector(
                                  onTap: () =>
                                      openUserProfile(context, m.userId),
                                  child: UserHeadIcon(
                                      userId: m.userId, name: m.name, size: 32),
                                ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                    m.isGuest ? '${m.name} (invitado)' : m.name,
                                    style: PixelFonts.body(size: 23)),
                                if (!_equalSplit) ...[
                                  const SizedBox(height: 4),
                                  TextFormField(
                                    key: ValueKey(
                                        'share-${m.isGuest}-${m.userId}'),
                                    initialValue: m.customShare > 0
                                        ? _numText(m.customShare)
                                        : '',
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
                ],
                const SizedBox(height: 8),
                PixelCard(
                  title: 'Resumen',
                  style: PixelStyle.wood,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total: ${Fmt.money(total)}'),
                      Text('Pagó: ${paidByName ?? '—'}'),
                      if (_byItems) ...[
                        Text('Ítems: ${_items.length}'),
                        Text('Participan: ${_itemShares.length}'),
                      ] else ...[
                        Text('Participan: ${included.length}'),
                        if (_equalSplit && included.isNotEmpty)
                          Text('A cada uno le toca: ${Fmt.money(perHead)}'),
                        const SizedBox(height: 8),
                        Text('Suma shares: ${Fmt.money(sumShares)}'),
                      ],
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
  /// Id del usuario, o del invitado si [isGuest].
  final String userId;
  final String name;
  final bool isGuest;

  /// Ya no está en el grupo (aparece porque estaba en este gasto).
  final bool isFormer;
  bool included = true;
  num customShare = 0;

  _Member({
    required this.userId,
    required this.name,
    this.isGuest = false,
    this.isFormer = false,
  });

  Participant get participant => Participant(userId, isGuest: isGuest);
}
