import '../../core/supabase.dart';

class GroupsRepo {
  /// Tus grupos. Con [archived] en true, solo los archivados; si no, solo
  /// los activos. El archivado es del grupo (vale para todos sus miembros).
  /// Los grupos directos (gastos entre dos amigos) quedan afuera salvo con
  /// [includeDirect].
  Future<List<Map<String, dynamic>>> listMyGroups(
      {bool archived = false, bool includeDirect = false}) async {
    AppSupabase.requireAuth();
    final uid = AppSupabase.uid!;

    // groups!inner: el filtro sobre groups.archived_at descarta la fila entera.
    var q = AppSupabase.client
        .from('group_members')
        .select(
          'group_id, joined_at, '
          'groups!inner(id, name, created_at, archived_at, direct_key, '
          'group_members(user_id, profiles(display_name)))',
        )
        .eq('user_id', uid);
    if (!includeDirect) q = q.isFilter('groups.direct_key', null);
    q = archived
        ? q.not('groups.archived_at', 'is', null)
        : q.isFilter('groups.archived_at', null);

    final rows = (await q.order('joined_at', ascending: false) as List)
        .cast<Map<String, dynamic>>();

    // Archivados: el más reciente primero.
    if (archived) {
      String at(Map<String, dynamic> r) =>
          ((r['groups'] as Map?)?['archived_at'] ?? '') as String;
      rows.sort((a, b) => at(b).compareTo(at(a)));
    }
    return rows;
  }

  /// Archiva o desarchiva el grupo para todos sus miembros.
  Future<void> setArchived(String groupId, bool archived) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.rpc(
      'set_group_archived',
      params: {'gid': groupId, 'archived': archived},
    );
  }

  Future<String> createGroup({required String name}) async {
    AppSupabase.requireAuth();

    final dbg = await AppSupabase.client.rpc('debug_auth');
    print('DEBUG_AUTH => $dbg');

    final group = await AppSupabase.client
        .from('groups')
        .insert({'name': name})
        .select('id')
        .single();

    final groupId = group['id'] as String;

    return groupId;
  }

  /// Nombre del grupo (o null si no existe / no sos miembro).
  Future<String?> getGroupName(String groupId) async {
    return (await getGroup(groupId))?['name'] as String?;
  }

  /// Nombre, creador y fecha de archivado del grupo (o null si no existe /
  /// no sos miembro).
  Future<Map<String, dynamic>?> getGroup(String groupId) async {
    return AppSupabase.client
        .from('groups')
        .select('name, created_by, archived_at, direct_key')
        .eq('id', groupId)
        .maybeSingle();
  }

  /// Grupo directo entre vos y [friendId] (gastos solo entre los dos,
  /// aislados de los grupos). Lo crea si no existe. Devuelve su id.
  Future<String> getOrCreateDirectGroup(String friendId) async {
    AppSupabase.requireAuth();
    final id = await AppSupabase.client.rpc(
      'get_or_create_direct_group',
      params: {'friend': friendId},
    );
    return id as String;
  }

  /// Borra el grupo con miembros, tareas, gastos y pagos (cascada en la DB).
  /// Lo puede hacer cualquier miembro.
  Future<void> deleteGroup(String groupId) async {
    AppSupabase.requireAuth();
    final deleted = await AppSupabase.client
        .from('groups')
        .delete()
        .eq('id', groupId)
        .select('id');
    if ((deleted as List).isEmpty) {
      throw Exception('Solo quien creó el grupo puede borrarlo');
    }
  }

  /// Sale del grupo. Si eras quien lo administraba, pasa al miembro más
  /// antiguo. Devuelve true si eras el último y el grupo se borró.
  Future<bool> leaveGroup(String groupId) async {
    AppSupabase.requireAuth();
    final res = await AppSupabase.client
        .rpc('leave_group', params: {'gid': groupId}) as Map<String, dynamic>;
    if (res['ok'] == true) return res['group_deleted'] == true;
    switch (res['error']) {
      case 'not_member':
        throw Exception('Ya no sos miembro de este grupo');
      default:
        throw Exception('No se pudo salir del grupo');
    }
  }

  /// Invitados del grupo: personas sin cuenta, solo para este grupo.
  Future<List<Map<String, dynamic>>> listGuests(String groupId) async {
    final rows = await AppSupabase.client
        .from('group_guests')
        .select('id, name')
        .eq('group_id', groupId)
        .order('name');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  /// Agrega un invitado y devuelve su id.
  Future<String> addGuest(String groupId, String name) async {
    AppSupabase.requireAuth();
    final row = await AppSupabase.client
        .from('group_guests')
        .insert({'group_id': groupId, 'name': name.trim()})
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Falla si el invitado ya tiene gastos o pagos registrados.
  Future<void> deleteGuest(String guestId) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('group_guests').delete().eq('id', guestId);
  }

  Future<List<Map<String, dynamic>>> listMembers(String groupId) async {
    final rows = await AppSupabase.client
        .from('group_members')
        .select('user_id, role, profiles(display_name)')
        .eq('group_id', groupId)
        .order('role', ascending: true);

    return (rows as List).cast<Map<String, dynamic>>();
  }
}
