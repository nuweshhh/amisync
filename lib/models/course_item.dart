class CourseItem {
  final String code;
  final String name;
  final String type;
  final int? attended;
  final int? total;
  final String internal;
  final String? faculty;
  final String? credits;

  const CourseItem({
    required this.code,
    required this.name,
    required this.type,
    this.attended,
    this.total,
    required this.internal,
    this.faculty,
    this.credits,
  });

  bool get hasAttendance => attended != null && total != null && total! > 0;

  double get percentage =>
      hasAttendance ? (attended! / total!) * 100.0 : 0.0;

  CourseItem copyWith({
    String? faculty,
    String? credits,
  }) =>
      CourseItem(
        code: code,
        name: name,
        type: type,
        attended: attended,
        total: total,
        internal: internal,
        faculty: faculty ?? this.faculty,
        credits: credits ?? this.credits,
      );

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'type': type,
    'attended': attended,
    'total': total,
    'internal': internal,
    'faculty': faculty,
    'credits': credits,
  };

  factory CourseItem.fromJson(Map<String, dynamic> json) => CourseItem(
    code: (json['code'] ?? '').toString(),
    name: (json['name'] ?? 'Unknown Course').toString(),
    type: (json['type'] ?? '').toString(),
    attended: json['attended'] as int?,
    total: json['total'] as int?,
    internal: (json['internal'] ?? '').toString(),
    faculty: json['faculty']?.toString(),
    credits: json['credits']?.toString(),
  );
}