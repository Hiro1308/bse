import '../../core/supabase.dart';

/// Alguien del grupo: un usuario con cuenta o un invitado (sin cuenta).
class Participant {
  const Participant(this.id, {this.isGuest = false});
  final String id;
  final bool isGuest;

  @override
  bool operator ==(Object other) =>
      other is Participant && other.id == id && other.isGuest == isGuest;

  @override
  int get hashCode => Object.hash(id, isGuest);
}

class ExpensesRepo {
  Future<List<Map<String, dynamic>>> listExpenses(String groupId) async {
    final rows = await AppSupabase.client
        .from('expenses')
        .select('id, description, total, currency, expense_date, paid_by, '
            'paid_by_guest, '
            'profiles:profiles!expenses_paid_by_fkey(display_name), '
            'guest:group_guests!expenses_paid_by_guest_fkey(name)')
        .eq('group_id', groupId)
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false);

    return (rows as List).cast<Map<String, dynamic>>();
  }

  /// Un gasto con su reparto y sus ítems (si se cargó por ítems).
  Future<Map<String, dynamic>> getExpense(String expenseId) async {
    return await AppSupabase.client
        .from('expenses')
        .select('id, description, total, currency, expense_date, paid_by, '
            'paid_by_guest, '
            'payer:profiles!expenses_paid_by_fkey(display_name), '
            'payer_guest:group_guests!expenses_paid_by_guest_fkey(name), '
            'expense_shares(user_id, guest_id, share, '
            'profiles(display_name), group_guests(name)), '
            'expense_items(id, position, name, quantity, unit_price, total, '
            'for_everyone, expense_item_participants(user_id, guest_id, '
            'profiles(display_name), group_guests(name)))')
        .eq('id', expenseId)
        .order('position', referencedTable: 'expense_items')
        .single();
  }

  /// Crea ([expenseId] null) o reemplaza un gasto con su reparto y sus
  /// ítems, en una sola transacción. Devuelve el id del gasto.
  Future<String> saveExpense({
    String? expenseId,
    required String groupId,
    required String description,
    required Participant paidBy,
    required String currency,
    required num total,
    required DateTime expenseDate,
    required Map<Participant, num> shares,
    List<ExpenseItem> items = const [],
  }) async {
    AppSupabase.requireAuth();
    Map<String, dynamic> who(Participant p) => {
          'user_id': p.isGuest ? null : p.id,
          'guest_id': p.isGuest ? p.id : null,
        };
    final id = await AppSupabase.client.rpc('save_expense', params: {
      'p_expense_id': expenseId,
      'p_group_id': groupId,
      'p_description': description,
      'p_currency': currency,
      'p_total': total,
      'p_expense_date': expenseDate.toIso8601String().substring(0, 10),
      'p_paid_by': paidBy.isGuest ? null : paidBy.id,
      'p_paid_by_guest': paidBy.isGuest ? paidBy.id : null,
      'p_shares': [
        for (final e in shares.entries) {...who(e.key), 'share': e.value}
      ],
      'p_items': [
        for (final it in items)
          {
            'name': it.name,
            'quantity': it.quantity,
            'unit_price': it.unitPrice,
            'total': it.total,
            'for_everyone': it.forEveryone,
            'assignees': [
              if (!it.forEveryone)
                for (final p in it.assignees) who(p)
            ],
          }
      ],
    });
    return id as String;
  }

  /// Borra el gasto (reparto e ítems se borran en cascada).
  Future<void> deleteExpense(String expenseId) async {
    AppSupabase.requireAuth();
    final deleted = await AppSupabase.client
        .from('expenses')
        .delete()
        .eq('id', expenseId)
        .select('id');
    if ((deleted as List).isEmpty) {
      throw Exception('No se pudo borrar el gasto');
    }
  }
}

/// Un renglón del gasto: "Coca Zero x2 a $90 = $180", para todos o para
/// ciertas personas.
class ExpenseItem {
  ExpenseItem({
    required this.name,
    required this.quantity,
    required this.total,
    this.forEveryone = true,
    Set<Participant>? assignees,
  }) : assignees = assignees ?? {};

  String name;
  num quantity;

  /// Total del renglón (cantidad x precio unitario), en pesos con centavos.
  num total;
  bool forEveryone;

  /// Solo cuenta si [forEveryone] es false.
  Set<Participant> assignees;

  num get unitPrice => quantity == 0 ? 0 : total / quantity;

  ExpenseItem copy() => ExpenseItem(
        name: name,
        quantity: quantity,
        total: total,
        forEveryone: forEveryone,
        assignees: {...assignees},
      );
}
