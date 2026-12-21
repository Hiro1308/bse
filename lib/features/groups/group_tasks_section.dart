import 'package:material_ui/material_ui.dart';

import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/data/repos/tasks_repo.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Miembro elegible para asignar tareas.
class TaskMember {
  const TaskMember(this.id, this.name);
  final String id;
  final String name;
}

/// Sección "Tareas" del grupo: lista con check, quién la completó,
/// a quién está asignada, y alta/edición/borrado para cualquier miembro.
class GroupTasksSection extends StatefulWidget {
  const GroupTasksSection({
    super.key,
    required this.groupId,
    required this.membersFuture,
  });

  final String groupId;

  /// Filas de group_members con profiles(display_name).
  final Future<List<Map<String, dynamic>>> membersFuture;

  @override
  State<GroupTasksSection> createState() => _GroupTasksSectionState();
}

class _GroupTasksSectionState extends State<GroupTasksSection> {
  final _repo = TasksRepo();
  late Future<List<GroupTask>> _tasksF = _repo.listTasks(widget.groupId);
  final Set<String> _busy = {};
  String? _error;

  // Ojo: el callback de setState no puede devolver el Future (por eso el
  // cuerpo con llaves en vez de `=>`).
  void _reload() {
    setState(() {
      _tasksF = _repo.listTasks(widget.groupId);
    });
  }

  @override
  void didUpdateWidget(covariant GroupTasksSection old) {
    super.didUpdateWidget(old);
    // El botón "Actualizar" del grupo crea un membersFuture nuevo.
    if (old.membersFuture != widget.membersFuture) {
      _tasksF = _repo.listTasks(widget.groupId);
    }
  }

  Future<List<TaskMember>> _members() async {
    final rows = await widget.membersFuture;
    return rows
        .map((r) => TaskMember(
              (r['user_id'] ?? '').toString(),
              ((r['profiles'] as Map?)?['display_name'] ?? 'User').toString(),
            ))
        .where((m) => m.id.isNotEmpty)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Cuántas tareas se ven en la tarjeta; el resto en "Ver todas".
  static const int previewCount = 3;

  Future<void> _toggle(GroupTask t, bool done) async {
    setState(() {
      _busy.add(t.id);
      _error = null;
    });
    try {
      await _repo.setDone(t.id, done);
      if (!mounted) return;
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo actualizar la tarea: $e');
    } finally {
      if (mounted) setState(() => _busy.remove(t.id));
    }
  }

  /// Devuelve true si se creó, editó o borró algo.
  Future<bool> _openEditor([GroupTask? task]) async {
    final members = await _members().catchError((_) => <TaskMember>[]);
    if (!mounted) return false;
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TaskEditorSheet(
        groupId: widget.groupId,
        task: task,
        members: members,
        repo: _repo,
      ),
    );
    if (changed == true && mounted) _reload();
    return changed == true;
  }

  Future<void> _openAll() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AllTasksSheet(
        load: () => _repo.listTasks(widget.groupId),
        onToggle: (t, v) => _repo.setDone(t.id, v),
        onEdit: _openEditor,
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelSectionTitle(
          'Tareas',
          trailing: PixelButton(
            glyph: PixelGlyphs.plus,
            label: 'Nueva',
            style: PixelStyle.parchment,
            textSize: 8,
            depth: 3,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onPressed: () => _openEditor(),
          ),
        ),
        if (_error != null)
          PixelNotice(
            _error!,
            kind: PixelNoticeKind.error,
            margin: const EdgeInsets.only(bottom: 10),
          ),
        FutureBuilder<List<GroupTask>>(
          future: _tasksF,
          builder: (context, snap) {
            // Al recargar se mantiene la lista anterior (no colapsa ni salta).
            if (!snap.hasData && !snap.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: PixelLoader()),
              );
            }
            if (snap.hasError) {
              return PixelNotice(
                'Error tareas: ${snap.error}',
                kind: PixelNoticeKind.error,
              );
            }
            final tasks = snap.data ?? const [];
            if (tasks.isEmpty) {
              return const PixelNotice('Todavía no hay tareas');
            }
            final pending = tasks.where((t) => !t.isDone).length;
            final visible = tasks.take(previewCount).toList();
            final hidden = tasks.length - visible.length;
            return PixelCard(
              padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 0, 4),
                    child: Text(
                      pending == 0
                          ? '¡Todo completado!'
                          : '$pending pendiente${pending == 1 ? '' : 's'} de ${tasks.length}',
                      style: PixelFonts.body(
                          size: 19, color: PixelColors.inkMuted),
                    ),
                  ),
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const PixelDivider(),
                    _TaskRow(
                      task: visible[i],
                      busy: _busy.contains(visible[i].id),
                      onToggle: (v) => _toggle(visible[i], v),
                      onEdit: () => _openEditor(visible[i]),
                    ),
                  ],
                  if (hidden > 0) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: PixelButton(
                        label: 'Ver todas (${tasks.length})',
                        style: PixelStyle.parchment,
                        textSize: 8,
                        depth: 3,
                        expand: true,
                        onPressed: _openAll,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.busy,
    required this.onToggle,
    required this.onEdit,
  });

  final GroupTask task;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = task;
    final muted = PixelFonts.body(size: 18, color: PixelColors.inkMuted);

    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              height: 40,
              child: busy
                  ? const Center(child: PixelLoader(size: 4))
                  : Checkbox(
                      value: t.isDone,
                      onChanged: (v) => onToggle(v ?? false),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.text,
                      style: PixelFonts.body(
                        size: 22,
                        color:
                            t.isDone ? PixelColors.inkMuted : PixelColors.ink,
                      ).copyWith(
                        decoration:
                            t.isDone ? TextDecoration.lineThrough : null,
                        decorationColor: PixelColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Para:', style: muted),
                        if (t.forEveryone)
                          Text('Todos',
                              style:
                                  muted.copyWith(color: PixelColors.woodLight))
                        else
                          _Person(
                              id: t.assignedTo!,
                              name: t.assignedName ?? 'Alguien'),
                      ],
                    ),
                    if (t.isDone) ...[
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const PixelGlyph(PixelGlyphs.check,
                              size: 12, color: PixelColors.herbDark),
                          Text('Completó:',
                              style:
                                  muted.copyWith(color: PixelColors.herbDark)),
                          if (t.completedBy != null)
                            _Person(
                                id: t.completedBy!,
                                name: t.completedName ?? 'Alguien')
                          else
                            Text('—', style: muted),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabeza + nombre; al tocar abre el perfil.
class _Person extends StatelessWidget {
  const _Person({required this.id, required this.name});
  final String id;
  final String name;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openUserProfile(context, id),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserHeadIcon(userId: id, name: name, size: 18),
          const SizedBox(width: 3),
          Text(name, style: PixelFonts.body(size: 18, color: PixelColors.ink)),
        ],
      ),
    );
  }
}

// ============================================================
// Alta / edición / borrado
// ============================================================

class _TaskEditorSheet extends StatefulWidget {
  const _TaskEditorSheet({
    required this.groupId,
    required this.task,
    required this.members,
    required this.repo,
  });

  final String groupId;
  final GroupTask? task;
  final List<TaskMember> members;
  final TasksRepo repo;

  @override
  State<_TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<_TaskEditorSheet> {
  late final _text = TextEditingController(text: widget.task?.text ?? '');
  late String? _assignedTo = widget.task?.assignedTo;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.pop(context, true);
    } on ArgumentError catch (e) {
      if (mounted) setState(() => _error = e.message.toString());
    } catch (e) {
      if (mounted) setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() => _run(() => _isEdit
      ? widget.repo.updateTask(
          taskId: widget.task!.id,
          text: _text.text,
          assignedTo: _assignedTo,
        )
      : widget.repo.createTask(
          groupId: widget.groupId,
          text: _text.text,
          assignedTo: _assignedTo,
        ));

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar tarea'),
        content: Text('¿Borrar "${widget.task!.text}"? No se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => widget.repo.deleteTask(widget.task!.id));
  }

  Widget _target(String? id, String label, {String? userId}) {
    final selected = _assignedTo == id;
    return PixelButton(
      style: selected ? PixelStyle.gold : PixelStyle.parchment,
      selected: selected,
      depth: 3,
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      onPressed: _saving ? null : () => setState(() => _assignedTo = id),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (userId != null) ...[
            UserHeadIcon(userId: userId, name: label, size: 22),
            const SizedBox(width: 4),
          ],
          Text(label, style: PixelFonts.body(size: 20)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    // Si el asignado ya no es miembro, lo mostramos igual para no perderlo.
    final members = [...widget.members];
    final current = widget.task;
    if (current?.assignedTo != null &&
        !members.any((m) => m.id == current!.assignedTo)) {
      members.add(TaskMember(
          current!.assignedTo!, current.assignedName ?? 'Ex miembro'));
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Editar tarea' : 'Nueva tarea',
              style: PixelFonts.title(size: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              autofocus: !_isEdit,
              maxLength: GroupTask.maxTextLength,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Qué hay que hacer'),
            ),
            const SizedBox(height: 4),
            const PixelSectionTitle('Para'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _target(null, 'Todos'),
                for (final m in members) _target(m.id, m.name, userId: m.id),
              ],
            ),
            if (_error != null)
              PixelNotice(
                _error!,
                kind: PixelNoticeKind.error,
                margin: const EdgeInsets.only(top: 12),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_isEdit) ...[
                  PixelButton(
                    glyph: PixelGlyphs.trash,
                    label: 'Borrar',
                    style: PixelStyle.danger,
                    onPressed: _saving ? null : _delete,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: PixelButton(
                    glyph: PixelGlyphs.check,
                    label: _isEdit ? 'Guardar' : 'Crear tarea',
                    expand: true,
                    loading: _saving,
                    onPressed:
                        _saving || _text.text.trim().isEmpty ? null : _save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Modal con todas las tareas (scroll)
// ============================================================

class _AllTasksSheet extends StatefulWidget {
  const _AllTasksSheet({
    required this.load,
    required this.onToggle,
    required this.onEdit,
  });

  final Future<List<GroupTask>> Function() load;
  final Future<void> Function(GroupTask task, bool done) onToggle;
  final Future<bool> Function(GroupTask task) onEdit;

  @override
  State<_AllTasksSheet> createState() => _AllTasksSheetState();
}

class _AllTasksSheetState extends State<_AllTasksSheet> {
  List<GroupTask>? _tasks;
  final Set<String> _busy = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final tasks = await widget.load();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Error tareas: $e');
    }
  }

  Future<void> _toggle(GroupTask t, bool done) async {
    setState(() => _busy.add(t.id));
    try {
      await widget.onToggle(t, done);
      await _refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'No se pudo actualizar la tarea: $e');
      }
    } finally {
      if (mounted) setState(() => _busy.remove(t.id));
    }
  }

  Future<void> _edit(GroupTask t) async {
    if (await widget.onEdit(t)) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _tasks;
    final pending = tasks?.where((t) => !t.isDone).length ?? 0;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scroll) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Todas las tareas',
                        style: PixelFonts.title(size: 12)),
                  ),
                  if (tasks != null)
                    Text(
                      '$pending/${tasks.length} pendientes',
                      style: PixelFonts.body(
                          size: 19, color: PixelColors.inkMuted),
                    ),
                ],
              ),
            ),
            if (_error != null)
              PixelNotice(
                _error!,
                kind: PixelNoticeKind.error,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              ),
            Expanded(
              child: tasks == null
                  ? const Center(child: PixelLoader())
                  : tasks.isEmpty
                      ? const Center(
                          child: PixelNotice('Todavía no hay tareas'))
                      : ListView.separated(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(8, 0, 16, 24),
                          itemCount: tasks.length,
                          separatorBuilder: (_, __) => const PixelDivider(),
                          itemBuilder: (context, i) => _TaskRow(
                            task: tasks[i],
                            busy: _busy.contains(tasks[i].id),
                            onToggle: (v) => _toggle(tasks[i], v),
                            onEdit: () => _edit(tasks[i]),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }
}
