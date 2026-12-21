import 'package:material_ui/material_ui.dart';

import 'package:bse/core/format.dart';
import 'package:bse/data/repos/expenses_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Alguien a quien se le puede asignar un ítem.
class ItemPerson {
  const ItemPerson(this.participant, this.name);
  final Participant participant;
  final String name;
}

/// Redondea a centavos.
num toCents(num v) => (v * 100).round() / 100;

/// Texto de un número sin decimales de más: 2 → "2", 2.5 → "2.5".
String numText(num v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

num? parseNum(String text) => num.tryParse(text.trim().replaceAll(',', '.'));

/// Reparto de un gasto por ítems: cada ítem se divide en partes iguales entre
/// sus asignados ([everyone] si es "para todos"). Se trabaja en centavos y los
/// centavos que sobran van a los primeros, así la suma da exacto el total.
Map<Participant, num> sharesFromItems(
  List<ExpenseItem> items,
  List<Participant> everyone,
) {
  final cents = <Participant, int>{};
  for (final item in items) {
    var people = item.forEveryone
        ? everyone
        : everyone.where(item.assignees.contains).toList();
    // Asignados que ya no están en la lista (no debería pasar): igual cuentan.
    if (!item.forEveryone) {
      people = [
        ...people,
        ...item.assignees.where((p) => !everyone.contains(p)),
      ];
    }
    if (people.isEmpty) people = everyone;
    if (people.isEmpty) continue;

    final total = (item.total * 100).round();
    final base = total ~/ people.length;
    var rest = total - base * people.length;
    for (final p in people) {
      final extra = rest > 0 ? 1 : 0;
      rest -= extra;
      cents[p] = (cents[p] ?? 0) + base + extra;
    }
  }
  return {
    for (final e in cents.entries)
      if (e.value > 0) e.key: e.value / 100,
  };
}

/// Resultado del editor: el ítem guardado, o [deleted].
class ItemEditResult {
  const ItemEditResult.saved(this.item) : deleted = false;
  const ItemEditResult.deleted()
      : item = null,
        deleted = true;
  final ExpenseItem? item;
  final bool deleted;
}

/// Abre el editor de un ítem. Con [item] edita (y permite borrar).
Future<ItemEditResult?> showItemEditor(
  BuildContext context, {
  ExpenseItem? item,
  required List<ItemPerson> people,
}) {
  return showModalBottomSheet<ItemEditResult>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _ItemEditor(item: item, people: people),
  );
}

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({this.item, required this.people});
  final ExpenseItem? item;
  final List<ItemPerson> people;

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _qty =
      TextEditingController(text: numText(widget.item?.quantity ?? 1));
  final _price = TextEditingController();

  /// false: el precio cargado es por unidad; true: es el total del renglón.
  bool _priceIsTotal = false;
  late bool _forEveryone = widget.item?.forEveryone ?? true;
  late final Set<Participant> _assignees = {...?widget.item?.assignees};
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
    // Si el total no sale exacto de unidad x cantidad (ej. 3 por $100),
    // se edita por total para no perder centavos.
    final unit = toCents(item.unitPrice);
    if (toCents(unit * item.quantity) == toCents(item.total)) {
      _price.text = numText(unit);
    } else {
      _priceIsTotal = true;
      _price.text = numText(item.total);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  num get _quantity => parseNum(_qty.text) ?? 0;
  num get _priceValue => parseNum(_price.text) ?? 0;

  num get _rowTotal =>
      toCents(_priceIsTotal ? _priceValue : _priceValue * _quantity);
  num get _unit => _quantity == 0 ? 0 : _rowTotal / _quantity;

  void _stepQty(int delta) {
    final next = (_quantity + delta);
    if (next < 1) return;
    setState(() => _qty.text = numText(next));
  }

  /// Al cambiar Unidad / Total, se convierte el precio para no perderlo.
  void _setPriceMode(bool isTotal) {
    if (isTotal == _priceIsTotal) return;
    final converted = isTotal ? _priceValue * _quantity : _unit;
    setState(() {
      _priceIsTotal = isTotal;
      if (_price.text.trim().isNotEmpty) {
        _price.text = numText(toCents(converted));
      }
    });
  }

  void _togglePerson(Participant p) {
    setState(() {
      if (_forEveryone) {
        _forEveryone = false;
        _assignees
          ..clear()
          ..add(p);
      } else if (_assignees.contains(p)) {
        _assignees.remove(p);
        if (_assignees.isEmpty) _forEveryone = true;
      } else {
        _assignees.add(p);
        if (_assignees.length == widget.people.length) {
          _forEveryone = true;
          _assignees.clear();
        }
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Poné un nombre');
    if (_quantity <= 0) {
      return setState(() => _error = 'La cantidad tiene que ser mayor a 0');
    }
    if (parseNum(_price.text) == null || _priceValue < 0) {
      return setState(() => _error = 'Poné un precio');
    }
    Navigator.pop(
      context,
      ItemEditResult.saved(ExpenseItem(
        name: name,
        quantity: _quantity,
        total: _rowTotal,
        forEveryone: _forEveryone,
        assignees: _forEveryone ? {} : {..._assignees},
      )),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => PixelButton(
        label: label,
        textSize: 8,
        depth: 3,
        selected: selected,
        style: selected ? PixelStyle.gold : PixelStyle.parchment,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        onPressed: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    final inset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + inset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(editing ? 'Editar ítem' : 'Nuevo ítem',
                  style: PixelFonts.title(size: 12)),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                autofocus: !editing,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                style: PixelFonts.body(),
                decoration: const InputDecoration(
                    labelText: 'Ítem', hintText: 'Ej: Coca Zero'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  PixelIconButton(
                    tooltip: 'Menos',
                    glyph: PixelGlyphs.chevronDown,
                    size: 40,
                    onPressed: () => _stepQty(-1),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _qty,
                      textAlign: TextAlign.center,
                      style: PixelFonts.body(),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PixelIconButton(
                    tooltip: 'Más',
                    glyph: PixelGlyphs.chevronUp,
                    size: 40,
                    onPressed: () => _stepQty(1),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PixelSegmented<bool>(
                options: const [(false, 'Por unidad'), (true, 'Total renglón')],
                selected: _priceIsTotal,
                onChanged: _setPriceMode,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _price,
                style: PixelFonts.body(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText:
                      _priceIsTotal ? 'Total del renglón' : 'Precio por unidad',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(
                '${numText(_quantity)} × ${Fmt.money(_unit)} = '
                '${Fmt.money(_rowTotal)}',
                style: PixelFonts.body(size: 20, color: PixelColors.inkMuted),
              ),
              const SizedBox(height: 16),
              Text('¿Para quién?', style: PixelFonts.title(size: 10)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip('Todos', _forEveryone, () {
                    setState(() {
                      _forEveryone = true;
                      _assignees.clear();
                    });
                  }),
                  for (final person in widget.people)
                    _chip(
                      person.name,
                      !_forEveryone && _assignees.contains(person.participant),
                      () => _togglePerson(person.participant),
                    ),
                ],
              ),
              if (_error != null)
                PixelNotice(_error!,
                    kind: PixelNoticeKind.error,
                    margin: const EdgeInsets.only(top: 12)),
              const SizedBox(height: 16),
              PixelButton(
                glyph: PixelGlyphs.save,
                label: editing ? 'Guardar ítem' : 'Agregar ítem',
                expand: true,
                onPressed: _save,
              ),
              if (editing) ...[
                const SizedBox(height: 8),
                PixelButton(
                  glyph: PixelGlyphs.trash,
                  label: 'Borrar ítem',
                  style: PixelStyle.danger,
                  expand: true,
                  onPressed: () =>
                      Navigator.pop(context, const ItemEditResult.deleted()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Renglón de la lista de ítems: "Coca Zero ×2 · Todos   $180".
class ExpenseItemTile extends StatelessWidget {
  const ExpenseItemTile({
    super.key,
    required this.item,
    required this.nameOf,
    this.onTap,
  });

  final ExpenseItem item;
  final String Function(Participant) nameOf;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final who =
        item.forEveryone ? 'Todos' : item.assignees.map(nameOf).join(', ');
    final qty = item.quantity == 1
        ? ''
        : ' ×${numText(item.quantity)} (${Fmt.money(toCents(item.unitPrice))} c/u)';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: PixelSlot(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: PixelListTile(
          dense: true,
          title: '${item.name}$qty',
          subtitle: who,
          onTap: onTap,
          trailing:
              Text(Fmt.money(item.total), style: PixelFonts.display(size: 9)),
        ),
      ),
    );
  }
}
