import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bse/data/models/bank_account.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Logo 8-bit del banco, sin suavizado.
class BankLogo extends StatelessWidget {
  const BankLogo(this.bank, {super.key, this.size = 32});

  final Bank bank;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: bank.label,
      image: true,
      child: Image.asset(
        bank.logo,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
      ),
    );
  }
}

/// Copia [text] y avisa con un snackbar.
Future<void> copyAccountNumber(BuildContext context, BankAccount a) async {
  await Clipboard.setData(ClipboardData(text: a.number));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Copiado: ${a.bank.label} ${a.currency.label} ${a.number}'),
      duration: const Duration(seconds: 2),
    ));
}

/// Cuentas de banco de un perfil, separadas por banco. Tocá una para
/// copiar el número.
class BankAccountsCard extends StatelessWidget {
  const BankAccountsCard({
    super.key,
    required this.accounts,
    this.emptyText = 'Sin cuentas de banco',
  });

  final List<BankAccount> accounts;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final grouped = BankAccount.byBank(accounts);
    return PixelCard(
      title: 'Cuentas de banco',
      child: grouped.isEmpty
          ? Text(
              emptyText,
              style: PixelFonts.body(size: 22, color: PixelColors.inkMuted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tocá una cuenta para copiar el número',
                  style: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
                ),
                for (final entry in grouped.entries) ...[
                  const SizedBox(height: 10),
                  _BankGroup(bank: entry.key, accounts: entry.value),
                ],
              ],
            ),
    );
  }
}

class _BankGroup extends StatelessWidget {
  const _BankGroup({required this.bank, required this.accounts});

  final Bank bank;
  final List<BankAccount> accounts;

  @override
  Widget build(BuildContext context) {
    return PixelSlot(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BankLogo(bank, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bank.label,
                  style: PixelFonts.title(size: 11, color: PixelColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final a in accounts)
            PixelListTile(
              dense: true,
              title: a.number,
              subtitle: a.currency.label,
              leading: SizedBox(
                width: 32,
                child: Text(
                  a.currency.symbol,
                  textAlign: TextAlign.center,
                  style: PixelFonts.title(size: 9, color: PixelColors.herbDark),
                ),
              ),
              trailing: const PixelGlyph(
                PixelGlyphs.copy,
                size: 18,
                color: PixelColors.ink,
              ),
              onTap: () => copyAccountNumber(context, a),
            ),
        ],
      ),
    );
  }
}

/// Editor de tus cuentas: filas con banco, moneda y número.
class BankAccountsEditorCard extends StatefulWidget {
  const BankAccountsEditorCard({super.key});

  @override
  State<BankAccountsEditorCard> createState() => _BankAccountsEditorCardState();
}

class _EditRow {
  _EditRow({required this.bank, required this.currency, String number = ''})
      : number = TextEditingController(text: number);

  Bank bank;
  AccountCurrency currency;
  final TextEditingController number;

  BankAccount get value =>
      BankAccount(bank: bank, currency: currency, number: number.text.trim());
}

class _BankAccountsEditorCardState extends State<BankAccountsEditorCard> {
  final _repo = ProfileRepo();
  final _rows = <_EditRow>[];
  List<BankAccount> _saved = const [];

  bool _loading = true;
  bool _saving = false;
  String? _msg;
  bool _msgOk = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.number.dispose();
    }
    super.dispose();
  }

  void _apply(List<BankAccount> accounts) {
    for (final r in _rows) {
      r.number.dispose();
    }
    _rows
      ..clear()
      ..addAll([
        for (final a in accounts)
          _newRow(bank: a.bank, currency: a.currency, number: a.number),
      ]);
    _saved = accounts;
  }

  _EditRow _newRow({
    Bank bank = Bank.itau,
    AccountCurrency currency = AccountCurrency.uyu,
    String number = '',
  }) {
    final r = _EditRow(bank: bank, currency: currency, number: number);
    r.number.addListener(() => setState(() {}));
    return r;
  }

  Future<void> _load() async {
    try {
      final p = await _repo.getMyProfile();
      if (!mounted) return;
      setState(() {
        _apply(p?.bankAccounts ?? const []);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _msg = 'No se pudieron cargar tus cuentas: $e';
        _msgOk = false;
      });
    }
  }

  List<BankAccount> get _current => [
        for (final r in _rows)
          if (r.number.text.trim().isNotEmpty) r.value,
      ];

  bool get _dirty {
    final cur = _current;
    if (cur.length != _saved.length) return true;
    for (var i = 0; i < cur.length; i++) {
      if (cur[i] != _saved[i]) return true;
    }
    // Filas nuevas todavía vacías no cuentan como cambio.
    return false;
  }

  void _add() {
    if (_rows.length >= BankAccount.maxAccounts) return;
    // La nueva fila arranca con el banco de la última, que suele repetirse.
    final last = _rows.isEmpty ? null : _rows.last;
    setState(() {
      _rows.add(_newRow(bank: last?.bank ?? Bank.itau));
      _msg = null;
    });
  }

  void _remove(_EditRow r) {
    setState(() {
      _rows.remove(r);
      _msg = null;
    });
    r.number.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      final saved = await _repo.updateMyBankAccounts(_current);
      if (!mounted) return;
      setState(() {
        _apply(saved);
        _msg = 'Cuentas guardadas';
        _msgOk = true;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _msg = e.message.toString();
        _msgOk = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _msg = 'No se pudo guardar: $e';
        _msgOk = false;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const PixelCard(
        title: 'Cuentas de banco',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: PixelLoader()),
        ),
      );
    }

    return PixelCard(
      title: 'Cuentas de banco',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _rows.isEmpty
                ? 'Agregá tus cuentas para que tus amigos te puedan pagar'
                : 'Tus amigos las ven en tu perfil y copian el número tocándolo',
            style: PixelFonts.body(size: 20, color: PixelColors.inkMuted),
          ),
          for (final r in _rows) ...[
            const SizedBox(height: 12),
            _AccountRowEditor(
              key: ObjectKey(r),
              row: r,
              onChanged: () => setState(() {}),
              onRemove: () => _remove(r),
            ),
          ],
          const SizedBox(height: 12),
          PixelButton(
            glyph: PixelGlyphs.plus,
            label: 'Agregar cuenta',
            style: PixelStyle.parchment,
            expand: true,
            onPressed:
                _rows.length < BankAccount.maxAccounts && !_saving ? _add : null,
          ),
          if (_msg != null)
            PixelNotice(
              _msg!,
              kind: _msgOk ? PixelNoticeKind.success : PixelNoticeKind.error,
              margin: const EdgeInsets.only(top: 10),
            ),
          const SizedBox(height: 10),
          PixelButton(
            glyph: PixelGlyphs.check,
            label: 'Guardar cuentas',
            expand: true,
            loading: _saving,
            onPressed: _dirty && !_saving ? _save : null,
          ),
        ],
      ),
    );
  }
}

class _AccountRowEditor extends StatelessWidget {
  const _AccountRowEditor({
    super.key,
    required this.row,
    required this.onChanged,
    required this.onRemove,
  });

  final _EditRow row;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return PixelSlot(
      style: PixelStyle.parchment,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.bank.label,
                  style: PixelFonts.title(size: 10, color: PixelColors.ink),
                ),
              ),
              PixelIconButton(
                tooltip: 'Quitar cuenta',
                glyph: PixelGlyphs.trash,
                style: PixelStyle.danger,
                size: 34,
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final b in Bank.values)
                PixelButton(
                  tooltip: b.label,
                  selected: b == row.bank,
                  style: b == row.bank ? PixelStyle.gold : PixelStyle.parchment,
                  depth: 3,
                  padding: const EdgeInsets.all(4),
                  onPressed: () {
                    row.bank = b;
                    onChanged();
                  },
                  child: BankLogo(b, size: 28),
                ),
            ],
          ),
          const SizedBox(height: 10),
          PixelSegmented<AccountCurrency>(
            options: [
              for (final c in AccountCurrency.values) (c, c.label),
            ],
            selected: row.currency,
            onChanged: (c) {
              row.currency = c;
              onChanged();
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: row.number,
            maxLength: BankAccount.maxNumberLength,
            keyboardType: TextInputType.text,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z \-/.]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Número de cuenta',
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}
