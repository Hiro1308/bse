import '../../core/supabase.dart';
import 'expenses_repo.dart' show Participant;

class BalancesRepo {
  Future<List<Map<String, dynamic>>> getGroupBalances(String groupId) async {
    final res = await AppSupabase.client
        .rpc('get_group_balances', params: {'gid': groupId});
    return (res as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getGroupDebts(String groupId) async {
    final res = await AppSupabase.client
        .rpc('get_group_debts', params: {'gid': groupId});
    return (res as List).cast<Map<String, dynamic>>();
  }

  /// Registra que [from] le pagó [amount] a [to] (o, con [forgiven], que
  /// [to] le perdonó esa deuda). Cualquier miembro del grupo lo puede hacer.
  Future<void> paySettlement({
    required String groupId,
    required Participant from,
    required Participant to,
    required num amount,
    bool forgiven = false,
  }) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('settlements').insert({
      'kind': forgiven ? 'forgiven' : 'payment',
      'group_id': groupId,
      'from_user': from.isGuest ? null : from.id,
      'from_guest': from.isGuest ? from.id : null,
      'to_user': to.isGuest ? null : to.id,
      'to_guest': to.isGuest ? to.id : null,
      'amount': amount,
    });
  }

  /// Pagos y deudas perdonadas del grupo, más nuevos primero.
  Future<List<Map<String, dynamic>>> listSettlements(String groupId) async {
    final rows = await AppSupabase.client
        .from('settlements')
        .select('id, amount, date, kind, from_user, to_user, '
            'from_guest, to_guest, '
            'from_p:profiles!settlements_from_user_fkey(display_name), '
            'to_p:profiles!settlements_to_user_fkey(display_name), '
            'from_g:group_guests!settlements_from_guest_fkey(name), '
            'to_g:group_guests!settlements_to_guest_fkey(name)')
        .eq('group_id', groupId)
        .order('created_at', ascending: false);
    return (rows as List).cast<Map<String, dynamic>>();
  }

  /// Deshace un pago / perdón: la deuda vuelve a aparecer.
  Future<void> deleteSettlement(String settlementId) async {
    AppSupabase.requireAuth();
    final deleted = await AppSupabase.client
        .from('settlements')
        .delete()
        .eq('id', settlementId)
        .select('id');
    if ((deleted as List).isEmpty) {
      throw Exception('No se pudo deshacer');
    }
  }

  Future<List<Map<String, dynamic>>> getPairDebtDetail({
    required String groupId,
    required String a,
    required String b,
  }) async {
    final res = await AppSupabase.client.rpc(
      'get_pair_debt_detail',
      params: {'gid': groupId, 'a': a, 'b': b},
    );
    return (res as List).cast<Map<String, dynamic>>();
  }
}
