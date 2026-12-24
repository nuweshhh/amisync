import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import '../models/task_item.dart';
import '../models/time_slots.dart';
import '../theme/liquid_glass.dart';
import 'settings_service.dart';

typedef _DaySlotMap = Map<int, String>;

class WidgetService {
  static const _pkg = 'com.nuweshhh.amisync';
  static const dailyProvider = '$_pkg.DailyRoutineWidgetProvider';
  static const deadlinesProvider = '$_pkg.DeadlinesWidgetProvider';
  static const weeklyProvider = '$_pkg.WeeklyRoutineWidgetProvider';

  /// Checks if the user's Android launcher supports 1-tap widget pinning.
  static Future<bool> isPinSupported() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Prompts Android to pin one of AmiSync's 3 widgets directly to the Home Screen.
  /// Pass the exact Kotlin provider class name from AmizoneWidgets.kt
  /// (e.g., 'DailyRoutineWidget', 'TasksWidget', 'WeeklyTableWidget').
  static Future<bool> pinWidget(String providerClassName) async {
    final supported = await isPinSupported();
    if (!supported) return false;
    await HomeWidget.requestPinWidget(
      androidName: providerClassName,
      qualifiedAndroidName: '$_pkg.$providerClassName',
    );
    return true;
  }

  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  static bool get _useDarkWidget =>
      AppSettings.widgetTheme.value == 'follow'
          ? ThemeController.isDark
          : true;

  static bool get _useTransparentWidget =>
      AppSettings.widgetTheme.value == 'transparent';

  /// Updates Daily Routine (wide 4x2) & Weekly Table (aligned 4x3) widgets.

  static Future<void> updateTimetableWidgets(List<dynamic> events) async {
    if (!Platform.isAndroid) return;
    final dark = _useDarkWidget;
    final transparent = _useTransparentWidget;

    try {
      await HomeWidget.renderFlutterWidget(
        SizedBox(
          width: 400,
          height: 172,
          child: _DailyWidgetView(
            events: events,
            isDark: dark,
            isTransparent: transparent,
          ),
        ),
        key: 'daily_widget_img',
        logicalSize: const Size(400, 172),
        pixelRatio: 1.4,
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: dailyProvider);
    } catch (e) {
      debugPrint('Daily widget update failed: $e');
    }

    try {
      await HomeWidget.renderFlutterWidget(
        SizedBox(
          width: 390,
          height: 235,
          child: _WeeklyTableWidgetView(
            events: events,
            isDark: dark,
            isTransparent: transparent,
          ),
        ),
        key: 'weekly_widget_img',
        logicalSize: const Size(390, 235),
        pixelRatio: 1.4,
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: weeklyProvider);
    } catch (e) {
      debugPrint('Weekly widget update failed: $e');
    }
  }

  /// Updates Upcoming Deadlines (wide 4x2) widget.
  static Future<void> updateDeadlinesWidget(List<TaskItem> tasks) async {
    if (!Platform.isAndroid) return;
    final dark = _useDarkWidget;
    final transparent = _useTransparentWidget;

    try {
      await HomeWidget.renderFlutterWidget(
        SizedBox(
          width: 400,
          height: 172,
          child: _DeadlinesWidgetView(
            tasks: tasks,
            isDark: dark,
            isTransparent: transparent,
          ),
        ),
        key: 'deadlines_widget_img',
        logicalSize: const Size(400, 172),
        pixelRatio: 1.4,
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: deadlinesProvider);
    } catch (e) {
      debugPrint('Deadlines widget update failed: $e');
    }
  }

  static String _shortTime(String? raw) {
    if (raw == null) return '--:--';
    final parts = raw.split(' ');
    if (parts.length < 2 || parts[1].length < 5) return '--:--';
    return parts[1].substring(0, 5);
  }

  static bool _isSameDay(String? rawStart, DateTime target) {
    if (rawStart == null || rawStart.length < 10) return false;
    final datePart = rawStart.substring(0, 10);
    final targetStr =
        '${target.year}/${target.month.toString().padLeft(2, '0')}/${target.day.toString().padLeft(2, '0')}';
    return datePart == targetStr;
  }
}

class _WidgetFrame extends StatelessWidget {
  final String title;
  final String trailing;
  final bool isDark;
  final bool isTransparent;
  final Widget child;

  const _WidgetFrame({
    required this.title,
    required this.trailing,
    required this.isDark,
    this.isTransparent = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
    isDark ? const Color(0xFFF4F7FC) : const Color(0xFF0F172A);
    final accent = isDark ? const Color(0xFF7CC0FF) : const Color(0xFF2563EB);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: isTransparent ? const Color(0x8A080C18) : null,
          gradient: isTransparent
              ? null
              : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF0A0F1E), Color(0xFF141E36)]
                : const [Color(0xFFF5F8FE), Color(0xFFE2ECF9)],
          ),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: isTransparent ? 0.24 : 0.18)
                : Colors.white.withValues(alpha: 0.9),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    decoration: TextDecoration.none,
                  ),
                ),
                const Spacer(),
                Text(
                  trailing,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// 1. FULL-WIDTH DAILY ROUTINE WIDGET (4x2)
class _DailyWidgetView extends StatelessWidget {
  final List<dynamic> events;
  final bool isDark;
  final bool isTransparent;

  const _DailyWidgetView({
    required this.events,
    required this.isDark,
    required this.isTransparent,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayClasses = events
        .where((e) => WidgetService._isSameDay(e['start'] as String?, now))
        .take(4)
        .toList();

    final dateLabel = '${now.day} ${WidgetService._shortMonths[now.month - 1]}';
    final textPrimary =
    isDark ? const Color(0xFFF4F7FC) : const Color(0xFF0F172A);
    final textSecondary =
    isDark ? const Color(0xFF9AA5B8) : const Color(0xFF475569);
    final accent = isDark ? const Color(0xFF7CC0FF) : const Color(0xFF2563EB);
    final rowBg = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.white.withValues(alpha: 0.72);

    return _WidgetFrame(
      title: 'Today\'s Classes',
      trailing: dateLabel,
      isDark: isDark,
      isTransparent: isTransparent,
      child: todayClasses.isEmpty
          ? Center(
        child: Text(
          'No classes scheduled today',
          style: TextStyle(
            fontSize: 12.5,
            color: textSecondary,
            decoration: TextDecoration.none,
          ),
        ),
      )
          : Column(
        children: todayClasses.map((item) {
          final start = WidgetService._shortTime(item['start'] as String?);
          final title = (item['title'] ?? 'Class').toString();
          final room = (item['RoomNo'] ?? '').toString().trim();
          return Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: rowBg,
              ),
              child: Row(
                children: [
                  Text(
                    start,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  if (room.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      'R$room',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: textSecondary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 2. FULL-WIDTH UPCOMING DEADLINES WIDGET (4x2)
class _DeadlinesWidgetView extends StatelessWidget {
  final List<TaskItem> tasks;
  final bool isDark;
  final bool isTransparent;

  const _DeadlinesWidgetView({
    required this.tasks,
    required this.isDark,
    required this.isTransparent,
  });

  (String, Color) _dueTag(DateTime due) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final diff = dueDay.difference(today).inDays;
    if (diff < 0) return ('Overdue', const Color(0xFFEF4444));
    if (diff == 0) return ('Today', const Color(0xFFD97706));
    if (diff == 1) return ('Tomorrow', const Color(0xFFF59E0B));
    return (
    '${due.day} ${WidgetService._shortMonths[due.month - 1]}',
    isDark ? const Color(0xFF7CC0FF) : const Color(0xFF2563EB),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = tasks.where((t) => !t.isDone).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final top = upcoming.take(4).toList();

    final textPrimary =
    isDark ? const Color(0xFFF4F7FC) : const Color(0xFF0F172A);
    final textSecondary =
    isDark ? const Color(0xFF9AA5B8) : const Color(0xFF475569);
    final rowBg = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.white.withValues(alpha: 0.72);

    return _WidgetFrame(
      title: 'Upcoming Deadlines',
      trailing: '${upcoming.length} pending',
      isDark: isDark,
      isTransparent: isTransparent,
      child: top.isEmpty
          ? Center(
        child: Text(
          'All clear — no pending deadlines',
          style: TextStyle(
            fontSize: 12.5,
            color: textSecondary,
            decoration: TextDecoration.none,
          ),
        ),
      )
          : Column(
        children: top.map((task) {
          final (label, color) = _dueTag(task.dueDate);
          return Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: rowBg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      task.courseCode != null &&
                          task.courseCode!.isNotEmpty
                          ? '${task.courseCode} · ${task.title}'
                          : task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: color.withValues(alpha: 0.18),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: color,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 3. TIMESLOT-ALIGNED WEEKLY ROUTINE TABLE WIDGET (4x3)
class _WeeklyTableWidgetView extends StatelessWidget {
  final List<dynamic> events;
  final bool isDark;
  final bool isTransparent;

  const _WeeklyTableWidgetView({
    required this.events,
    required this.isDark,
    required this.isTransparent,
  });

  int? _weekdayFromRaw(String? rawStart) {
    if (rawStart == null || rawStart.length < 10) return null;
    final parts = rawStart.substring(0, 10).split('/');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d).weekday;
  }

  @override
  Widget build(BuildContext context) {
    final activeSlots = AppSettings.slots.value;
    final grid = <int, _DaySlotMap>{};
    int maxUsedSlot = 0;

    for (final e in events) {
      final wd = _weekdayFromRaw(e['start'] as String?);
      final slotIdx = CollegeSlot.matchSlotIndex(e, activeSlots);
      if (wd != null && wd >= 1 && wd <= 6 && slotIdx != null) {
        final code = (e['CourseCode'] ?? '').toString().trim();
        grid.putIfAbsent(wd, () => {})[slotIdx] =
        code.isNotEmpty ? code : 'CLS';
        if (slotIdx > maxUsedSlot) maxUsedSlot = slotIdx;
      }
    }

    final visibleSlots =
    activeSlots.where((s) => s.index <= maxUsedSlot).toList();
    final hasSaturday =
        AppSettings.includeSaturday.value || (grid[6] ?? {}).isNotEmpty;
    final dayCount = hasSaturday ? 6 : 5;

    final textPrimary =
    isDark ? const Color(0xFFF4F7FC) : const Color(0xFF0F172A);
    final textSecondary =
    isDark ? const Color(0xFF9AA5B8) : const Color(0xFF475569);
    final accent = isDark ? const Color(0xFF7CC0FF) : const Color(0xFF2563EB);
    final rowBg = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.55);
    final cellBg = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : Colors.white.withValues(alpha: 0.90);
    final blankBlockBg = isDark
        ? Colors.white.withValues(alpha: 0.03)
        : Colors.black.withValues(alpha: 0.03);
    final lunchBg =
    const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.15 : 0.18);
    final lunchText =
    isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

    return _WidgetFrame(
      title: 'Weekly Routine',
      trailing: hasSaturday ? 'Mon – Sat' : 'Mon – Fri',
      isDark: isDark,
      isTransparent: isTransparent,
      child: events.isEmpty || visibleSlots.isEmpty
          ? Center(
        child: Text(
          'Open Amizone & view a class week to fill table',
          style: TextStyle(
            fontSize: 11.5,
            color: textSecondary,
            decoration: TextDecoration.none,
          ),
        ),
      )
          : Column(
        children: [
          // Time Slot Header Row
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const SizedBox(width: 28),
                ...visibleSlots.map((slot) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        slot.startLabel,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w600,
                          color: slot.isLunch ? lunchText : textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          // Aligned Mon–Fri / Mon–Sat Rows
          ...List.generate(dayCount, (i) {
            final weekday = i + 1;
            final daySlots = grid[weekday] ?? {};
            return Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 3),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: rowBg,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 25,
                      child: Text(
                        WidgetService._dayLabels[i],
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: accent,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    ...visibleSlots.map((slot) {
                      // Lunch Break cell
                      if (slot.isLunch) {
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 1.5, vertical: 2.5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: lunchBg,
                            ),
                            child: Center(
                              child: Text(
                                'Lunch',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  color: lunchText,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      final code = daySlots[slot.index];

                      // Blank block for empty/gap slots
                      if (code == null) {
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 1.5, vertical: 2.5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: blankBlockBg,
                            ),
                          ),
                        );
                      }

                      // Scheduled class cell
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 1.5, vertical: 2.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: cellBg,
                          ),
                          child: Center(
                            child: Text(
                              code,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}