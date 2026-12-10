import '../../core/supabase.dart';

/// Tarea de un grupo (tabla group_tasks).
class GroupTask {
  const GroupTask({
    required this.id,
    required this.groupId,
    required this.text,
    this.assignedTo,
    this.assignedName,
    this.completedBy,
    this.completedName,
    this.completedAt,
  });

  static const int maxTextLength = 200;

  static const columns =
      'id, group_id, text, assigned_to, completed_by, completed_at, '
      'assignee:profiles!group_tasks_assigned_to_fkey(display_name), '
      'completer:profiles!group_tasks_completed_by_fkey(display_name)';

  final String id;
  final String groupId;
  final String text;

  /// null = para todos.
  final String? assignedTo;
  final String? assignedName;

  final String? completedBy;
  final String? completedName;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;
  bool get forEveryone => assignedTo == null;

  factory GroupTask.fromRow(Map<String, dynamic> r) {
    String? name(Object? m) => (m is Map) ? m['display_name'] as String? : null;
    final completedAt = r['completed_at'];
    return GroupTask(
      id: r['id'] as String,
      groupId: r['group_id'] as String,
      text: (r['text'] ?? '').toString(),
      assignedTo: r['assigned_to'] as String?,
      assignedName: name(r['assignee']),
      completedBy: r['completed_by'] as String?,
      completedName: name(r['completer']),
      completedAt: completedAt is String
          ? DateTime.tryParse(completedAt)?.toLocal()
          : null,
    );
  }
}

class TasksRepo {
  /// Pendientes primero, después completadas; dentro de cada grupo por creación.
  Future<List<GroupTask>> listTasks(String groupId) async {
    final rows = await AppSupabase.client
        .from('group_tasks')
        .select(GroupTask.columns)
        .eq('group_id', groupId)
        .order('created_at', ascending: true);
    final tasks = (rows as List)
        .map((r) => GroupTask.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
    tasks.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return 0; // sort es estable: conserva el orden por created_at
    });
    return tasks;
  }

  String _clean(String text) {
    final t = text.trim();
    if (t.isEmpty) throw ArgumentError('Escribí la tarea');
    if (t.length > GroupTask.maxTextLength) {
      throw ArgumentError(
          'La tarea puede tener hasta ${GroupTask.maxTextLength} caracteres');
    }
    return t;
  }

  Future<void> createTask({
    required String groupId,
    required String text,
    String? assignedTo,
  }) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('group_tasks').insert({
      'group_id': groupId,
      'text': _clean(text),
      'assigned_to': assignedTo,
    });
  }

  Future<void> updateTask({
    required String taskId,
    required String text,
    String? assignedTo,
  }) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('group_tasks').update({
      'text': _clean(text),
      'assigned_to': assignedTo,
    }).eq('id', taskId);
  }

  /// Marca o desmarca. Quién la completó lo registra la base (trigger).
  Future<void> setDone(String taskId, bool done) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('group_tasks').update({
      'completed_at': done ? DateTime.now().toUtc().toIso8601String() : null,
    }).eq('id', taskId);
  }

  Future<void> deleteTask(String taskId) async {
    AppSupabase.requireAuth();
    await AppSupabase.client.from('group_tasks').delete().eq('id', taskId);
  }
}
