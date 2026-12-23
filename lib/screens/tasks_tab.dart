import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/course_item.dart';
import '../models/task_item.dart';
import '../theme/liquid_glass.dart';

class TasksTab extends StatefulWidget {
  final List<TaskItem> tasks;
  final List<CourseItem> courses;
  final ValueChanged<List<TaskItem>> onTasksChanged;

  const TasksTab({
    super.key,
    required this.tasks,
    required this.courses,
    required this.onTasksChanged,
  });

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  int _filterIndex = 0;
  static const _filters = ['Upcoming', 'Assignments', 'Tests', 'Done'];
  static const _taskTypes = ['Assignment', 'Class Test', 'Lab', 'Exam'];
  static const _reminderOptions = <(int?, String)>[
    (null, 'Off'),
    (0, 'At time'),
    (15, '15m before'),
    (60, '1h before'),
    (1440, '1d before'),
  ];

  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  Color _typeColor(String type, GlassPalette p) {
    switch (type) {
      case 'Class Test':
        return const Color(0xFFF59E0B);
      case 'Exam':
        return const Color(0xFFEF4444);
      case 'Lab':
        return const Color(0xFFA855F7);
      default:
        return p.accent;
    }
  }

  String _formatTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final mer = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $mer';
  }

  (String, Color) _dueBadge(DateTime due, bool isDone, GlassPalette p) {
    if (isDone) return ('Done', const Color(0xFF22C55E));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final diff = dueDay.difference(today).inDays;

    if (due.isBefore(now) && diff <= 0) {
      return ('Overdue', const Color(0xFFEF4444));
    }
    if (diff == 0) return ('Today', const Color(0xFFF59E0B));
    if (diff == 1) return ('Tomorrow', const Color(0xFFFB923C));
    if (diff <= 3) return ('In ${diff}d', p.accent);
    return ('${due.day} ${_shortMonths[due.month - 1]}', p.textSecondary);
  }

  void _toggleDone(TaskItem task) {
    final updated = widget.tasks
        .map((t) => t.id == task.id ? t.copyWith(isDone: !t.isDone) : t)
        .toList();
    widget.onTasksChanged(updated);
  }

  void _deleteTask(TaskItem task) {
    final updated = widget.tasks.where((t) => t.id != task.id).toList();
    widget.onTasksChanged(updated);
  }

  Future<void> _confirmDelete(TaskItem task) async {
    final p = GlassPalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.modalBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Delete Task?', style: TextStyle(color: p.textPrimary)),
        content: Text(
          'Remove "${task.title}" and cancel its reminder?',
          style: TextStyle(color: p.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _deleteTask(task);
    }
  }

  Future<void> _openTaskEditor({TaskItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String selectedType = existing?.type ?? 'Assignment';
    String? selectedCode = existing?.courseCode;
    String? selectedCourseName = existing?.courseName;
    final defaultDue = DateTime.now().add(const Duration(days: 1));
    DateTime selectedDue = existing?.dueDate ??
        DateTime(defaultDue.year, defaultDue.month, defaultDue.day, 9, 0);
    int? selectedReminder =
    existing != null ? existing.reminderMinutesBefore : 60;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = GlassPalette.of(ctx);

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bottomInset =
                MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.paddingOf(ctx).bottom;

            return ClipRRect(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(30)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
                  decoration: BoxDecoration(
                    color: p.modalBg,
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
                    border: Border(
                      top: BorderSide(color: p.chipBorder, width: 1),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: p.textMuted.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              existing == null
                                  ? 'New Deadline'
                                  : 'Edit Deadline',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: p.textPrimary,
                              ),
                            ),
                            const Spacer(),
                            if (existing != null)
                              GestureDetector(
                                onTap: () {
                                  _deleteTask(existing);
                                  Navigator.pop(ctx);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(11),
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.14),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.delete_outline_rounded,
                                          size: 16, color: Color(0xFFEF4444)),
                                      SizedBox(width: 4),
                                      Text(
                                        'Delete',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFEF4444),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        TextField(
                          controller: titleCtrl,
                          autofocus: existing == null,
                          style: TextStyle(color: p.textPrimary, fontSize: 15),
                          decoration: _glassInputDecoration(
                            'e.g. DBMS Normalization Assignment',
                            p,
                          ),
                        ),
                        const SizedBox(height: 14),

                        Text(
                          'Type',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _taskTypes.map((type) {
                            final active = selectedType == type;
                            final color = _typeColor(type, p);
                            return GestureDetector(
                              onTap: () =>
                                  setModalState(() => selectedType = type),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: active
                                      ? color.withValues(alpha: 0.20)
                                      : p.chipBg,
                                  border: Border.all(
                                    color: active
                                        ? color.withValues(alpha: 0.65)
                                        : p.chipBorder,
                                    width: 0.9,
                                  ),
                                ),
                                child: Text(
                                  type,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: active ? color : p.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),

                        Text(
                          'Subject',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _SubjectChip(
                                label: 'General',
                                selected: selectedCode == null,
                                palette: p,
                                onTap: () => setModalState(() {
                                  selectedCode = null;
                                  selectedCourseName = null;
                                }),
                              ),
                              ...widget.courses.map((c) {
                                final isPicked = selectedCode == c.code;
                                return _SubjectChip(
                                  label: c.code.isNotEmpty ? c.code : c.name,
                                  selected: isPicked,
                                  palette: p,
                                  onTap: () => setModalState(() {
                                    selectedCode = c.code;
                                    selectedCourseName = c.name;
                                  }),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Date + Time Row
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: selectedDue,
                                    firstDate: DateTime(2024),
                                    lastDate: DateTime(2030),
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedDue = DateTime(
                                        picked.year,
                                        picked.month,
                                        picked.day,
                                        selectedDue.hour,
                                        selectedDue.minute,
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: p.chipBg,
                                    border: Border.all(color: p.chipBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.event_rounded,
                                          size: 17, color: p.accent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${selectedDue.day} ${_shortMonths[selectedDue.month - 1]} ${selectedDue.year}',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: ctx,
                                    initialTime:
                                    TimeOfDay.fromDateTime(selectedDue),
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedDue = DateTime(
                                        selectedDue.year,
                                        selectedDue.month,
                                        selectedDue.day,
                                        picked.hour,
                                        picked.minute,
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: p.chipBg,
                                    border: Border.all(color: p.chipBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.schedule_rounded,
                                          size: 17, color: p.accent),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatTime(selectedDue),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Push Notification Reminder chips
                        Row(
                          children: [
                            Icon(Icons.notifications_active_outlined,
                                size: 15, color: p.accent),
                            const SizedBox(width: 6),
                            Text(
                              'Remind Me',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _reminderOptions.map((opt) {
                            final (mins, label) = opt;
                            final active = selectedReminder == mins;
                            return GestureDetector(
                              onTap: () =>
                                  setModalState(() => selectedReminder = mins),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: active
                                      ? p.accent.withValues(alpha: 0.20)
                                      : p.chipBg,
                                  border: Border.all(
                                    color: active
                                        ? p.accent.withValues(alpha: 0.65)
                                        : p.chipBorder,
                                    width: 0.9,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: active ? p.accent : p.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),

                        TextField(
                          controller: notesCtrl,
                          maxLines: 2,
                          style:
                          TextStyle(color: p.textPrimary, fontSize: 13.5),
                          decoration: _glassInputDecoration(
                            'Optional notes (syllabus, room, link...)',
                            p,
                          ),
                        ),
                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: GestureDetector(
                            onTap: () {
                              final title = titleCtrl.text.trim();
                              if (title.isEmpty) return;

                              final List<TaskItem> next;
                              if (existing == null) {
                                final created = TaskItem(
                                  id: DateTime.now()
                                      .microsecondsSinceEpoch
                                      .toString(),
                                  title: title,
                                  type: selectedType,
                                  courseCode: selectedCode,
                                  courseName: selectedCourseName,
                                  dueDate: selectedDue,
                                  reminderMinutesBefore: selectedReminder,
                                  notes: notesCtrl.text.trim(),
                                );
                                next = [...widget.tasks, created];
                              } else {
                                next = widget.tasks
                                    .map((t) => t.id == existing.id
                                    ? t.copyWith(
                                  title: title,
                                  type: selectedType,
                                  courseCode: selectedCode,
                                  courseName: selectedCourseName,
                                  dueDate: selectedDue,
                                  reminderMinutesBefore:
                                  selectedReminder,
                                  clearReminder:
                                  selectedReminder == null,
                                  notes: notesCtrl.text.trim(),
                                )
                                    : t)
                                    .toList();
                              }

                              widget.onTasksChanged(next);
                              Navigator.pop(ctx);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: LinearGradient(
                                  colors: p.isDark
                                      ? const [
                                    Color(0xFF8CC4FF),
                                    Color(0xFF5A9DF2)
                                  ]
                                      : const [
                                    Color(0xFF3B82F6),
                                    Color(0xFF1D4ED8)
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  existing == null
                                      ? 'Add Deadline'
                                      : 'Save Changes',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.isDark
                                        ? const Color(0xFF060C18)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _glassInputDecoration(String hint, GlassPalette p) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: p.textMuted, fontSize: 14),
      filled: true,
      fillColor: p.chipBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.chipBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.accent.withValues(alpha: 0.7)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final navBottom = MediaQuery.viewPaddingOf(context).bottom;
    final filtered = widget.tasks.where((t) {
      switch (_filterIndex) {
        case 0:
          return !t.isDone;
        case 1:
          return !t.isDone && (t.type == 'Assignment' || t.type == 'Lab');
        case 2:
          return !t.isDone && (t.type == 'Class Test' || t.type == 'Exam');
        case 3:
          return t.isDone;
        default:
          return true;
      }
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: LiquidGlassSurface(
                borderRadius: 20,
                blur: 18,
                rimOpacity: 0.24,
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: List.generate(_filters.length, (i) {
                    final selected = i == _filterIndex;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _filterIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: selected
                                ? (p.isDark
                                ? Colors.white.withValues(alpha: 0.15)
                                : p.accent.withValues(alpha: 0.14))
                                : null,
                            border: selected
                                ? Border.all(
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.18)
                                  : p.accent.withValues(alpha: 0.28),
                              width: 0.8,
                            )
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              _filters[i],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected ? p.textPrimary : p.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            Expanded(
              child: filtered.isEmpty
                  ? Center(
                child: Padding(
                  padding:
                  EdgeInsets.fromLTRB(28, 0, 28, navBottom + 110),
                  child: LiquidGlassSurface(
                    borderRadius: 26,
                    useBlur: false,
                    rimOpacity: 0.20,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.task_alt_rounded,
                            size: 34, color: p.accent),
                        const SizedBox(height: 10),
                        Text(
                          _filterIndex == 3
                              ? 'No Completed Tasks Yet'
                              : 'All Clear',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Tap + Add Deadline to track assignments, labs, or class tests with reminders.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
                  : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding:
                EdgeInsets.fromLTRB(16, 2, 16, navBottom + 165),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final task = filtered[index];
                  final typeColor = _typeColor(task.type, p);
                  final (dueLabel, dueColor) =
                  _dueBadge(task.dueDate, task.isDone, p);

                  return GestureDetector(
                    onTap: () => _openTaskEditor(existing: task),
                    child: LiquidGlassSurface(
                      borderRadius: 22,
                      useBlur: false,
                      rimOpacity: 0.20,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _toggleDone(task),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: task.isDone
                                    ? const Color(0xFF22C55E)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: task.isDone
                                      ? const Color(0xFF22C55E)
                                      : p.textMuted,
                                  width: 1.6,
                                ),
                              ),
                              child: task.isDone
                                  ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    decoration: task.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: task.isDone
                                        ? p.textMuted
                                        : p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment:
                                  WrapCrossAlignment.center,
                                  children: [
                                    _MiniTag(
                                      label: task.type,
                                      color: typeColor,
                                    ),
                                    if (task.courseCode != null &&
                                        task.courseCode!.isNotEmpty)
                                      _MiniTag(
                                        label: task.courseCode!,
                                        color: p.textSecondary,
                                      ),
                                    Text(
                                      _formatTime(task.dueDate),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.textMuted,
                                      ),
                                    ),
                                    if (task.reminderMinutesBefore !=
                                        null &&
                                        !task.isDone)
                                      Icon(
                                        Icons
                                            .notifications_active_rounded,
                                        size: 13,
                                        color: p.accent,
                                      ),
                                  ],
                                ),
                                if (task.notes.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                    task.notes,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color:
                                  dueColor.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color:
                                    dueColor.withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  dueLabel,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: dueColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () => _confirmDelete(task),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),

        Positioned(
          right: 20,
          bottom: navBottom + 104,
          child: GestureDetector(
            onTap: () => _openTaskEditor(),
            child: LiquidGlassSurface(
              borderRadius: 22,
              blur: 20,
              tint: p.accent.withValues(alpha: p.isDark ? 0.25 : 0.90),
              rimOpacity: 0.45,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: p.isDark ? p.textPrimary : Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Add Deadline',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.isDark ? p.textPrimary : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SubjectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final GlassPalette palette;
  final VoidCallback onTap;

  const _SubjectChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? palette.accent.withValues(alpha: 0.20)
              : palette.chipBg,
          border: Border.all(
            color: selected
                ? palette.accent.withValues(alpha: 0.65)
                : palette.chipBorder,
            width: 0.9,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? palette.accent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 0.7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}