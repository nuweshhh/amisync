class CollegeSlot {
  final int index;
  final int startMinutes; // minutes from midnight (24h)
  final int endMinutes;
  final bool isLunch;

  const CollegeSlot({
    required this.index,
    required this.startMinutes,
    required this.endMinutes,
    this.isLunch = false,
  });

  String get startLabel => format12Hour(startMinutes);
  String get endLabel => format12Hour(endMinutes);
  String get meridiem => startMinutes >= 12 * 60 ? 'PM' : 'AM';

  static String format12Hour(int totalMins) {
    final h24 = (totalMins ~/ 60) % 24;
    final m = totalMins % 60;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  CollegeSlot copyWith({
    int? index,
    int? startMinutes,
    int? endMinutes,
    bool? isLunch,
  }) =>
      CollegeSlot(
        index: index ?? this.index,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
        isLunch: isLunch ?? this.isLunch,
      );

  Map<String, dynamic> toJson() => {
    'index': index,
    'startMinutes': startMinutes,
    'endMinutes': endMinutes,
    'isLunch': isLunch,
  };

  factory CollegeSlot.fromJson(Map<String, dynamic> json) => CollegeSlot(
    index: (json['index'] as num?)?.toInt() ?? 0,
    startMinutes: (json['startMinutes'] as num?)?.toInt() ?? 555,
    endMinutes: (json['endMinutes'] as num?)?.toInt() ?? 605,
    isLunch: json['isLunch'] == true,
  );

  static const List<CollegeSlot> standard = [
    CollegeSlot(index: 0, startMinutes: 9 * 60 + 15, endMinutes: 10 * 60 + 5),
    CollegeSlot(index: 1, startMinutes: 10 * 60 + 10, endMinutes: 11 * 60),
    CollegeSlot(index: 2, startMinutes: 11 * 60 + 5, endMinutes: 11 * 60 + 55),
    CollegeSlot(index: 3, startMinutes: 12 * 60, endMinutes: 12 * 60 + 50),
    CollegeSlot(
      index: 4,
      startMinutes: 12 * 60 + 50,
      endMinutes: 13 * 60 + 50,
      isLunch: true,
    ),
    CollegeSlot(index: 5, startMinutes: 13 * 60 + 50, endMinutes: 14 * 60 + 40),
    CollegeSlot(index: 6, startMinutes: 14 * 60 + 45, endMinutes: 15 * 60 + 35),
    CollegeSlot(index: 7, startMinutes: 15 * 60 + 40, endMinutes: 16 * 60 + 30),
    CollegeSlot(index: 8, startMinutes: 16 * 60 + 35, endMinutes: 17 * 60 + 25),
  ];

  /// Converts Amizone start strings like "2026/11/20 01:50:00 PM" to 24h minutes.
  static int? parseMinutes(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return null;
    final hm = parts[1].split(':');
    if (hm.length < 2) return null;
    int? hour = int.tryParse(hm[0]);
    final int? minute = int.tryParse(hm[1]);
    if (hour == null || minute == null) return null;

    final mer = parts.length >= 3 ? parts[2].toUpperCase() : '';
    if (mer == 'PM' && hour < 12) {
      hour += 12;
    } else if (hour >= 1 && hour <= 6) {
      hour += 12;
    }
    return hour * 60 + minute;
  }

  /// Finds the matching slot index for an Amizone event using active slots.
  static int? matchSlotIndex(dynamic event, [List<CollegeSlot>? activeSlots]) {
    if (event is! Map) return null;
    final mins = parseMinutes(event['start'] as String?);
    if (mins == null) return null;

    final list = activeSlots ?? standard;
    int? bestIndex;
    int bestDiff = 25;
    for (final slot in list) {
      if (slot.isLunch) continue;
      final diff = (mins - slot.startMinutes).abs();
      if (diff <= bestDiff) {
        bestDiff = diff;
        bestIndex = slot.index;
      }
    }
    return bestIndex;
  }
}