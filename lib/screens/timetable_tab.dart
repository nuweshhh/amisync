import 'package:flutter/material.dart';
import '../models/time_slots.dart';
import '../services/settings_service.dart';
import '../theme/liquid_glass.dart';

class TimetableTab extends StatefulWidget {
  final List<dynamic> events;
  final DateTime weekStart;
  final ValueChanged<int> onChangeWeek;
  final ValueChanged<DateTime> onSelectDate;

  const TimetableTab({
    super.key,
    required this.events,
    required this.weekStart,
    required this.onChangeWeek,
    required this.onSelectDate,
  });

  @override
  State<TimetableTab> createState() => _TimetableTabState();
}

class _TimetableTabState extends State<TimetableTab> {
  int _selectedDayIndex = DateTime.now().weekday - 1;
  bool _calendarOpen = false;
  late DateTime _calendarMonth;

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _shortDayHeaders = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.weekStart.add(Duration(days: _selectedDayIndex));
    _calendarMonth = DateTime(initial.year, initial.month, 1);
  }

  void _toggleCalendar(DateTime currentSelected) {
    setState(() {
      _calendarOpen = !_calendarOpen;
      if (_calendarOpen) {
        _calendarMonth =
            DateTime(currentSelected.year, currentSelected.month, 1);
      }
    });
  }

  void _pickDate(DateTime date) {
    setState(() {
      _selectedDayIndex = date.weekday - 1;
      _calendarOpen = false;
    });
    widget.onSelectDate(date);
  }

  bool _isSameDay(String? rawStart, DateTime target) {
    if (rawStart == null || rawStart.length < 10) return false;
    final datePart = rawStart.substring(0, 10);
    final targetStr =
        '${target.year}/${target.month.toString().padLeft(2, '0')}/${target.day.toString().padLeft(2, '0')}';
    return datePart == targetStr;
  }

  bool _isSameDateObj(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _shortTime(String? raw) {
    if (raw == null) return '--:--';
    final parts = raw.split(' ');
    if (parts.length < 2 || parts[1].length < 5) return '--:--';
    return parts[1].substring(0, 5);
  }

  String _meridiem(String? raw) {
    if (raw == null) return '';
    final parts = raw.split(' ');
    return parts.length >= 3 ? parts[2] : '';
  }

  Color _parseAttendanceColor(String? raw, GlassPalette p) {
    final val = (raw ?? '').trim().toLowerCase();
    if (val.isEmpty) return p.accent;

    // Handle CSS named colors Amizone sometimes sends
    if (val == 'red' || val == 'crimson' || val == 'darkred') {
      return const Color(0xFFEF4444);
    }
    if (val == 'green' || val == 'limegreen' || val == 'darkgreen') {
      return const Color(0xFF4FCC4F);
    }
    if (val == 'blue' || val == 'steelblue') {
      return p.accent;
    }

    // Handle #RGB (4-char) and #RRGGBB (7-char) hex
    if (val.startsWith('#')) {
      var hex = val.substring(1);
      if (hex.length == 3) {
        hex = hex.split('').map((c) => '$c$c').join();
      }
      if (hex.length == 6) {
        final parsed = int.tryParse('0xFF$hex');
        if (parsed != null) return Color(parsed);
      }
    }

    return p.accent;
  }

  String _attendanceTooltip(String? raw) {
    final val = (raw ?? '').trim().toUpperCase();
    if (val == '#4FCC4F' || val == 'GREEN') return 'Present';
    if (val == '#3A87AD' || val == 'BLUE' || val.isEmpty) return 'Scheduled';
    if (val == 'RED' ||
        val == '#F00' ||
        val.startsWith('#F') ||
        val.startsWith('#E') ||
        val.startsWith('#D')) {
      return 'Absent';
    }
    return 'Marked';
  }

  /// Builds the ordered timeline entries, ending strictly at the last allotted class.
  List<_TimelineEntry> _buildTimelineEntries(
      List<dynamic> dayClasses,
      bool showGaps,
      List<CollegeSlot> activeSlots,
      ) {
    if (!showGaps) {
      return dayClasses.map((e) => _TimelineEntry.classEvent(e)).toList();
    }

    final slotMap = <int, List<dynamic>>{};
    final unmatched = <dynamic>[];

    for (final e in dayClasses) {
      final idx = CollegeSlot.matchSlotIndex(e, activeSlots);
      if (idx != null) {
        slotMap.putIfAbsent(idx, () => []).add(e);
      } else {
        unmatched.add(e);
      }
    }

    final entries = <_TimelineEntry>[];
    if (slotMap.isNotEmpty) {
      final lastSlotIdx = slotMap.keys.reduce((a, b) => a > b ? a : b);

      for (final slot in activeSlots) {
        if (slot.index > lastSlotIdx) break;

        if (slot.isLunch) {
          entries.add(_TimelineEntry.lunch(slot));
        } else if (slotMap.containsKey(slot.index)) {
          for (final ev in slotMap[slot.index]!) {
            entries.add(_TimelineEntry.classEvent(ev));
          }
        } else {
          entries.add(_TimelineEntry.freeSlot(slot));
        }
      }
    }

    for (final extra in unmatched) {
      entries.add(_TimelineEntry.classEvent(extra));
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final selectedDate = widget.weekStart.add(Duration(days: _selectedDayIndex));
    final dayClasses = widget.events
        .where((e) => _isSameDay(e['start'] as String?, selectedDate))
        .toList();

    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.showGaps,
      builder: (context, showGaps, _) {
        return ValueListenableBuilder<List<CollegeSlot>>(
          valueListenable: AppSettings.slots,
          builder: (context, activeSlots, _) {
            final entries = dayClasses.isEmpty
                ? <_TimelineEntry>[]
                : _buildTimelineEntries(dayClasses, showGaps, activeSlots);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Month dropdown + Weekly Arrows
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => _toggleCalendar(selectedDate),
                        child: LiquidGlassSurface(
                          borderRadius: 16,
                          useBlur: false,
                          tint: _calendarOpen
                              ? p.accent
                              .withValues(alpha: p.isDark ? 0.22 : 0.16)
                              : null,
                          rimOpacity: _calendarOpen ? 0.36 : 0.22,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                size: 15,
                                color: p.accent,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${_months[selectedDate.month - 1]} ${selectedDate.year}',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              AnimatedRotation(
                                turns: _calendarOpen ? 0.5 : 0.0,
                                duration: const Duration(milliseconds: 220),
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 19,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      _GlassIconPill(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => widget.onChangeWeek(-7),
                      ),
                      const SizedBox(width: 8),
                      _GlassIconPill(
                        icon: Icons.chevron_right_rounded,
                        onTap: () => widget.onChangeWeek(7),
                      ),
                    ],
                  ),
                ),

                // Collapsible Mini-Month Calendar Dropdown
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: _calendarOpen
                      ? _buildMiniCalendarDropdown(selectedDate, p)
                      : const SizedBox.shrink(),
                ),

                // Floating Day Strip
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LiquidGlassSurface(
                    borderRadius: 24,
                    blur: 18,
                    rimOpacity: 0.2,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Row(
                      children: List.generate(7, (index) {
                        final date =
                        widget.weekStart.add(Duration(days: index));
                        final isSelected = index == _selectedDayIndex;
                        final hasClasses = widget.events.any(
                                (e) => _isSameDay(e['start'] as String?, date));

                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                setState(() => _selectedDayIndex = index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: isSelected
                                    ? LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: p.isDark
                                      ? const [
                                    Color(0xFF9AC9FF),
                                    Color(0xFF69A7F5)
                                  ]
                                      : const [
                                    Color(0xFF3B82F6),
                                    Color(0xFF2563EB)
                                  ],
                                )
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                  BoxShadow(
                                    color:
                                    p.accent.withValues(alpha: 0.35),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _dayNames[index],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? (p.isDark
                                          ? const Color(0xFF0A1426)
                                          : Colors.white
                                          .withValues(alpha: 0.9))
                                          : p.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${date.day}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? (p.isDark
                                          ? const Color(0xFF060C18)
                                          : Colors.white)
                                          : p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedOpacity(
                                    opacity: hasClasses ? 1.0 : 0.0,
                                    duration: const Duration(milliseconds: 200),
                                    child: Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? (p.isDark
                                            ? const Color(0xFF060C18)
                                            : Colors.white)
                                            : p.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Class + Gap Timeline
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: entries.isEmpty
                        ? _EmptyDayState(key: ValueKey('empty_$selectedDate'))
                        : ListView.builder(
                      key: ValueKey('list_${selectedDate}_$showGaps'),
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        if (entry.isLunch) {
                          return _GapStrip(
                            slot: entry.slot!,
                            isLunch: true,
                            palette: p,
                          );
                        }
                        if (entry.isFree) {
                          return _GapStrip(
                            slot: entry.slot!,
                            isLunch: false,
                            palette: p,
                          );
                        }

                        final item = entry.event;
                        final startStr = item['start'] as String?;
                        final endStr = item['end'] as String?;
                        final attndHex = item['AttndColor'] as String?;
                        final attndColor =
                        _parseAttendanceColor(attndHex, p);

                        final faculty = (item['FacultyName'] ?? '')
                            .toString()
                            .replaceAll(RegExp(r'\[\d+\]'), '')
                            .replaceAll(',', ', ')
                            .replaceAll(RegExp(r'\s+'), ' ')
                            .trim();

                        final room =
                        (item['RoomNo'] ?? '').toString().trim();
                        final code =
                        (item['CourseCode'] ?? '').toString().trim();
                        final meta = [
                          if (room.isNotEmpty) 'Room $room',
                          if (code.isNotEmpty) code,
                        ].join('  ·  ');

                        return LiquidGlassSurface(
                          borderRadius: 24,
                          useBlur: false,
                          rimOpacity: 0.22,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              _TimeSquircle(
                                start: _shortTime(startStr),
                                end: _shortTime(endStr),
                                meridiem: _meridiem(startStr),
                                palette: p,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      (item['title'] ?? 'Unknown Subject')
                                          .toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        height: 1.25,
                                        letterSpacing: -0.2,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    if (faculty.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        faculty,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                    if (meta.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      Text(
                                        meta,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.2,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Tooltip(
                                message: _attendanceTooltip(attndHex),
                                child: _AttendanceMark(color: attndColor),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMiniCalendarDropdown(DateTime selectedDate, GlassPalette p) {
    final year = _calendarMonth.year;
    final month = _calendarMonth.month;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final leadingBlanks = DateTime(year, month, 1).weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final today = DateTime.now();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: LiquidGlassSurface(
        borderRadius: 24,
        blur: 22,
        tint: p.elevatedTint,
        rimOpacity: 0.30,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() {
                    _calendarMonth = DateTime(year, month - 1, 1);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.chevron_left_rounded,
                        size: 20, color: p.textPrimary),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '${_months[month - 1]} $year',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _pickDate(today),
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: p.accent.withValues(alpha: 0.16),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.38),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() {
                    _calendarMonth = DateTime(year, month + 1, 1);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.chevron_right_rounded,
                        size: 20, color: p.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: _shortDayHeaders
                  .map(
                    (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final dayNum = index - leadingBlanks + 1;
                final cellDate = DateTime(year, month, dayNum);
                final isSelected = _isSameDateObj(cellDate, selectedDate);
                final isToday = _isSameDateObj(cellDate, today);

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pickDate(cellDate),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      gradient: isSelected
                          ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: p.isDark
                            ? const [
                          Color(0xFF9AC9FF),
                          Color(0xFF69A7F5)
                        ]
                            : const [
                          Color(0xFF3B82F6),
                          Color(0xFF2563EB)
                        ],
                      )
                          : null,
                      border: !isSelected && isToday
                          ? Border.all(
                        color: p.accent.withValues(alpha: 0.7),
                        width: 1,
                      )
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? (p.isDark
                              ? const Color(0xFF060C18)
                              : Colors.white)
                              : isToday
                              ? p.accent
                              : p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineEntry {
  final dynamic event;
  final CollegeSlot? slot;
  final bool isLunch;
  final bool isFree;

  const _TimelineEntry._({
    this.event,
    this.slot,
    this.isLunch = false,
    this.isFree = false,
  });

  factory _TimelineEntry.classEvent(dynamic ev) => _TimelineEntry._(event: ev);
  factory _TimelineEntry.lunch(CollegeSlot s) =>
      _TimelineEntry._(slot: s, isLunch: true);
  factory _TimelineEntry.freeSlot(CollegeSlot s) =>
      _TimelineEntry._(slot: s, isFree: true);
}

/// Slim, readable indicator for Lunch Break (amber) or Free Slots (light green)
class _GapStrip extends StatelessWidget {
  final CollegeSlot slot;
  final bool isLunch;
  final GlassPalette palette;

  const _GapStrip({
    required this.slot,
    required this.isLunch,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isLunch
        ? (palette.isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706))
        : (palette.isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D));

    final bgColor = isLunch
        ? const Color(0xFFF59E0B)
        .withValues(alpha: palette.isDark ? 0.13 : 0.14)
        : const Color(0xFF4ADE80)
        .withValues(alpha: palette.isDark ? 0.12 : 0.16);

    final borderColor = isLunch
        ? const Color(0xFFF59E0B).withValues(alpha: 0.42)
        : const Color(0xFF4ADE80)
        .withValues(alpha: palette.isDark ? 0.38 : 0.48);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: bgColor,
        border: Border.all(
          color: borderColor,
          width: 0.9,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isLunch ? Icons.restaurant_rounded : Icons.coffee_outlined,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: 10),
          Text(
            isLunch ? 'Lunch Break' : 'Free Slot',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          const Spacer(),
          Text(
            '${slot.startLabel} – ${slot.endLabel}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: accent.withValues(alpha: 0.90),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSquircle extends StatelessWidget {
  final String start;
  final String end;
  final String meridiem;
  final GlassPalette palette;

  const _TimeSquircle({
    required this.start,
    required this.end,
    required this.meridiem,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 68,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.isDark
              ? [
            Colors.white.withValues(alpha: 0.13),
            Colors.white.withValues(alpha: 0.04),
          ]
              : [
            palette.accent.withValues(alpha: 0.10),
            palette.accent.withValues(alpha: 0.04),
          ],
        ),
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(34),
          side: BorderSide(
            color: palette.chipBorder,
            width: 0.9,
          ),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            start,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            end,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: palette.textSecondary,
            ),
          ),
          if (meridiem.isNotEmpty)
            Text(
              meridiem,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: palette.accent,
              ),
            ),
        ],
      ),
    );
  }
}

class _AttendanceMark extends StatelessWidget {
  final Color color;
  const _AttendanceMark({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Center(
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.65),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassIconPill extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassIconPill({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: LiquidGlassSurface(
        borderRadius: 14,
        useBlur: false,
        rimOpacity: 0.25,
        padding: const EdgeInsets.all(7),
        child: Icon(icon, size: 19, color: p.textPrimary),
      ),
    );
  }
}

class _EmptyDayState extends StatelessWidget {
  const _EmptyDayState({super.key});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: LiquidGlassSurface(
          borderRadius: 26,
          useBlur: false,
          rimOpacity: 0.18,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.nights_stay_rounded,
                size: 32,
                color: p.accent,
              ),
              const SizedBox(height: 10),
              Text(
                'No Classes Scheduled',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap the month above to jump to any date',
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}