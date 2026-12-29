/// Bancos que se pueden elegir. Logos 8-bit generados con
/// `node tool/banks/gen_bank_logos.js` (assets/banks/<id>.png, 32x32).
enum Bank {
  itau('itau', 'Itaú'),
  santander('santander', 'Santander'),
  bbva('bbva', 'BBVA'),
  scotiabank('scotiabank', 'Scotiabank'),
  prex('prex', 'Prex'),
  brou('brou', 'BROU');

  const Bank(this.id, this.label);

  final String id;
  final String label;

  String get logo => 'assets/banks/$id.png';

  static Bank? fromId(Object? id) {
    for (final b in values) {
      if (b.id == id) return b;
    }
    return null;
  }
}

enum AccountCurrency {
  uyu('UYU', 'Pesos', r'$'),
  usd('USD', 'Dólares', r'U$S');

  const AccountCurrency(this.code, this.label, this.symbol);

  final String code;
  final String label;
  final String symbol;

  static AccountCurrency fromCode(Object? code) =>
      code == usd.code ? usd : uyu;
}

/// Una cuenta de banco del perfil (un elemento de profiles.bank_accounts).
class BankAccount {
  const BankAccount({
    required this.bank,
    required this.currency,
    required this.number,
  });

  static const int maxAccounts = 20;
  static const int maxNumberLength = 40;

  final Bank bank;
  final AccountCurrency currency;
  final String number;

  Map<String, dynamic> toJson() => {
        'bank': bank.id,
        'currency': currency.code,
        'number': number,
      };

  /// null si el elemento está roto o es de un banco que ya no existe.
  static BankAccount? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final bank = Bank.fromId(raw['bank']);
    final number = (raw['number'] ?? '').toString().trim();
    if (bank == null || number.isEmpty) return null;
    return BankAccount(
      bank: bank,
      currency: AccountCurrency.fromCode(raw['currency']),
      number: number,
    );
  }

  static List<BankAccount> listFromJson(Object? raw) => raw is List
      ? raw.map(fromJson).whereType<BankAccount>().toList()
      : const [];

  /// Agrupadas por banco, en el orden de [Bank.values]; pesos antes que
  /// dólares dentro de cada banco.
  static Map<Bank, List<BankAccount>> byBank(List<BankAccount> accounts) {
    final out = <Bank, List<BankAccount>>{};
    for (final b in Bank.values) {
      final list = accounts.where((a) => a.bank == b).toList()
        ..sort((x, y) => x.currency.index.compareTo(y.currency.index));
      if (list.isNotEmpty) out[b] = list;
    }
    return out;
  }

  @override
  bool operator ==(Object other) =>
      other is BankAccount &&
      other.bank == bank &&
      other.currency == currency &&
      other.number == number;

  @override
  int get hashCode => Object.hash(bank, currency, number);
}
