import '../../core/supabase.dart';
import 'balances_repo.dart';
import 'groups_repo.dart';

/// Lo que hay entre vos y otra persona en un grupo.
/// [amount] > 0: te debe. [amount] < 0: le debés.
class GroupDebt {
  const GroupDebt({
    required this.groupId,
    required this.groupName,
    required this.amount,
    this.archived = false,
    this.direct = false,
  });

  final String groupId;
  final String groupName;
  final double amount;
  final bool archived;

  /// Gastos solo entre los dos (grupo directo, fuera de Grupos).
  final bool direct;
}

/// Saldo total con una persona, sumando todos los grupos que comparten.
class PersonBalance {
  PersonBalance({required this.userId, required this.name});

  final String userId;
  final String name;
  final List<GroupDebt> groups = [];

  /// > 0: te debe. < 0: le debés.
  double get total => groups.fold(0.0, (s, g) => s + g.amount);
}

class FriendBalancesRepo {
  final _groups = GroupsRepo();
  final _balances = BalancesRepo();

  /// Saldos con cada persona (con cuenta) en todos tus grupos, activos y
  /// archivados. Usa las mismas deudas que muestra cada grupo
  /// (get_group_debts), así los números coinciden. Los invitados sin cuenta
  /// no aparecen. Orden: primero a quienes más les debés.
  Future<List<PersonBalance>> listBalances() async {
    AppSupabase.requireAuth();
    final me = AppSupabase.uid!;

    final lists = await Future.wait([
      _groups.listMyGroups(includeDirect: true),
      _groups.listMyGroups(archived: true, includeDirect: true),
    ]);
    final groups = <({String id, String name, bool archived, bool direct})>[];
    for (var i = 0; i < 2; i++) {
      for (final r in lists[i]) {
        final g = (r['groups'] as Map?) ?? const {};
        final id = (g['id'] ?? r['group_id'] ?? '').toString();
        if (id.isEmpty) continue;
        final direct = g['direct_key'] != null;
        groups.add((
          id: id,
          name: direct
              ? 'Gastos entre ustedes'
              : (g['name'] ?? 'Grupo').toString(),
          archived: i == 1,
          direct: direct,
        ));
      }
    }

    final debts = await Future.wait([
      for (final g in groups) _balances.getGroupDebts(g.id),
    ]);

    // persona -> grupo -> monto neto
    final byPerson = <String, Map<int, double>>{};
    for (var i = 0; i < groups.length; i++) {
      for (final d in debts[i]) {
        final from = (d['from_user'] ?? '').toString();
        final to = (d['to_user'] ?? '').toString();
        final amount = (d['amount'] as num?)?.toDouble() ?? 0;
        if (amount == 0) continue;
        String other;
        double signed;
        if (from == me) {
          other = to;
          signed = -amount; // le debés
        } else if (to == me) {
          other = from;
          signed = amount; // te debe
        } else {
          continue;
        }
        final m = byPerson.putIfAbsent(other, () => {});
        m[i] = (m[i] ?? 0) + signed;
      }
    }
    if (byPerson.isEmpty) return [];

    // Nombres. Los ids que no son perfiles son invitados: quedan afuera.
    final rows = await AppSupabase.client
        .from('profiles')
        .select('id, display_name')
        .inFilter('id', byPerson.keys.toList());
    final names = {
      for (final r in (rows as List))
        (r['id'] as String):
            ((r['display_name'] ?? 'Usuario') as String).trim(),
    };

    final out = <PersonBalance>[];
    byPerson.forEach((uid, perGroup) {
      final name = names[uid];
      if (name == null) return;
      final p = PersonBalance(userId: uid, name: name);
      perGroup.forEach((i, amount) {
        if (amount.abs() < 0.01) return;
        p.groups.add(GroupDebt(
          groupId: groups[i].id,
          groupName: groups[i].name,
          amount: amount,
          archived: groups[i].archived,
          direct: groups[i].direct,
        ));
      });
      p.groups.sort((a, b) => a.amount.compareTo(b.amount));
      if (p.groups.isNotEmpty) out.add(p);
    });
    out.sort((a, b) => a.total.compareTo(b.total));
    return out;
  }
}
