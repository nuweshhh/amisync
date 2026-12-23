class TaskItem {
  final String id;
  final String title;
  final String type; // 'Assignment', 'Class Test', 'Lab', 'Exam'
  final String? courseCode;
  final String? courseName;
  final DateTime dueDate; // includes both date and time
  final int? reminderMinutesBefore; // null = off, 0 = at time, 15, 60, 1440
  final String notes;
  final bool isDone;

  const TaskItem({
    required this.id,
    required this.title,
    required this.type,
    this.courseCode,
    this.courseName,
    required this.dueDate,
    this.reminderMinutesBefore,
    this.notes = '',
    this.isDone = false,
  });

  int get notificationId => id.hashCode & 0x7FFFFFFF;

  TaskItem copyWith({
    String? title,
    String? type,
    String? courseCode,
    String? courseName,
    DateTime? dueDate,
    int? reminderMinutesBefore,
    bool clearReminder = false,
    String? notes,
    bool? isDone,
  }) =>
      TaskItem(
        id: id,
        title: title ?? this.title,
        type: type ?? this.type,
        courseCode: courseCode ?? this.courseCode,
        courseName: courseName ?? this.courseName,
        dueDate: dueDate ?? this.dueDate,
        reminderMinutesBefore: clearReminder
            ? null
            : (reminderMinutesBefore ?? this.reminderMinutesBefore),
        notes: notes ?? this.notes,
        isDone: isDone ?? this.isDone,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'type': type,
    'courseCode': courseCode,
    'courseName': courseName,
    'dueDate': dueDate.toIso8601String(),
    'reminderMinutesBefore': reminderMinutesBefore,
    'notes': notes,
    'isDone': isDone,
  };

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
    id: (json['id'] ?? '').toString(),
    title: (json['title'] ?? '').toString(),
    type: (json['type'] ?? 'Assignment').toString(),
    courseCode: json['courseCode']?.toString(),
    courseName: json['courseName']?.toString(),
    dueDate: DateTime.tryParse((json['dueDate'] ?? '').toString()) ??
        DateTime.now(),
    reminderMinutesBefore:
    (json['reminderMinutesBefore'] as num?)?.toInt(),
    notes: (json['notes'] ?? '').toString(),
    isDone: json['isDone'] == true,
  );
}