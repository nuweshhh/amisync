import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/course_item.dart';
import '../services/settings_service.dart';
import '../theme/liquid_glass.dart';

class CoursesTab extends StatefulWidget {
  final List<CourseItem> courses;
  final List<dynamic> timetableEvents;

  const CoursesTab({
    super.key,
    required this.courses,
    required this.timetableEvents,
  });

  @override
  State<CoursesTab> createState() => _CoursesTabState();
}

class _CoursesTabState extends State<CoursesTab> {
  int _segment = 0; // 0 = Attendance, 1 = Courses

  Color _statusColor(double pct, int targetPct, bool isDark) {
    if (pct >= math.min(95, targetPct + 10)) {
      return isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A);
    }
    if (pct >= targetPct) {
      return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    }
    return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
  }

  int _classesNeededForTarget(int attended, int total, int targetPct) {
    if (total <= 0 || targetPct >= 100) return 0;
    final t = targetPct / 100.0;
    if (attended / total >= t) return 0;
    return ((t * total - attended) / (1.0 - t)).ceil();
  }

  Map<String, String> _buildFacultyLookup() {
    final lookup = <String, String>{};
    for (final e in widget.timetableEvents) {
      if (e is! Map) continue;
      final code = (e['CourseCode'] ?? '').toString().trim().toUpperCase();
      final rawFaculty = (e['FacultyName'] ?? '').toString();
      if (code.isEmpty || rawFaculty.isEmpty) continue;
      final cleaned = rawFaculty
          .replaceAll(RegExp(r'\[\d+\]'), '')
          .replaceAll(',', ', ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleaned.isNotEmpty) {
        lookup[code] = cleaned;
      }
    }
    return lookup;
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    if (widget.courses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 100),
          child: LiquidGlassSurface(
            borderRadius: 28,
            useBlur: false,
            rimOpacity: 0.22,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.donut_large_rounded, size: 36, color: p.accent),
                const SizedBox(height: 12),
                Text(
                  'No Courses Loaded Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap the refresh button at the top right to sync your courses & attendance.',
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
      );
    }

    return Column(
      children: [
        // Liquid Glass Segmented Switcher: Attendance | Courses
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: LiquidGlassSurface(
            borderRadius: 20,
            blur: 18,
            rimOpacity: 0.24,
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _SegmentPill(
                  label: 'Attendance',
                  selected: _segment == 0,
                  palette: p,
                  onTap: () => setState(() => _segment = 0),
                ),
                _SegmentPill(
                  label: 'Courses',
                  selected: _segment == 1,
                  palette: p,
                  onTap: () => setState(() => _segment = 1),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _segment == 0
                ? _buildAttendanceList(p)
                : _buildCoursesList(p),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceList(GlassPalette p) {
    int sumAttended = 0;
    int sumTotal = 0;
    for (final c in widget.courses) {
      if (c.hasAttendance) {
        sumAttended += c.attended!;
        sumTotal += c.total!;
      }
    }
    final overallPct = sumTotal > 0 ? (sumAttended / sumTotal) * 100.0 : 0.0;

    return ValueListenableBuilder<int>(
      valueListenable: AppSettings.attendanceTarget,
      builder: (context, targetPct, _) {
        final overallColor = _statusColor(overallPct, targetPct, p.isDark);
        final overallNeeded =
        _classesNeededForTarget(sumAttended, sumTotal, targetPct);

        return ListView(
          key: ValueKey('attendance_view_$targetPct'),
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 115),
          children: [
            LiquidGlassSurface(
              borderRadius: 24,
              blur: 18,
              rimOpacity: 0.28,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              margin: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  _GlowingRing(
                    percent: overallPct,
                    color: overallColor,
                    size: 64,
                    strokeWidth: 6,
                    fontSize: 13.5,
                    palette: p,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Overall Attendance',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$sumAttended / $sumTotal classes attended',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: p.textSecondary,
                          ),
                        ),
                        if (overallNeeded > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Attend next $overallNeeded classes to reach $targetPct%',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.isDark
                                  ? const Color(0xFFFBBF24)
                                  : const Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            ...widget.courses.map((course) {
              final hasAttnd = course.hasAttendance;
              final pct = course.percentage;
              final ringColor = hasAttnd
                  ? _statusColor(pct, targetPct, p.isDark)
                  : p.textMuted;
              final needed = hasAttnd
                  ? _classesNeededForTarget(
                  course.attended!, course.total!, targetPct)
                  : 0;

              return LiquidGlassSurface(
                borderRadius: 22,
                useBlur: false,
                rimOpacity: 0.20,
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              letterSpacing: -0.2,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            hasAttnd
                                ? '${course.attended} / ${course.total} classes attended'
                                : 'Attendance not tracked',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: hasAttnd ? p.textSecondary : p.textMuted,
                            ),
                          ),
                          if (needed > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Attend next $needed ${needed == 1 ? 'class' : 'classes'} to reach $targetPct%',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: p.isDark
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFD97706),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    hasAttnd
                        ? _GlowingRing(
                      percent: pct,
                      color: ringColor,
                      size: 54,
                      strokeWidth: 5,
                      fontSize: 11.5,
                      palette: p,
                    )
                        : Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.chipBg,
                        border: Border.all(color: p.chipBorder),
                      ),
                      child: Center(
                        child: Text(
                          'N/A',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildCoursesList(GlassPalette p) {
    final facultyLookup = _buildFacultyLookup();

    return ListView.builder(
      key: const ValueKey('courses_view'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 115),
      itemCount: widget.courses.length,
      itemBuilder: (context, index) {
        final course = widget.courses[index];
        final teacher = (course.faculty != null && course.faculty!.isNotEmpty)
            ? course.faculty!
            : (facultyLookup[course.code.trim().toUpperCase()] ??
            'Not available yet');
        final internal = (course.internal.isEmpty || course.internal == 'NA')
            ? '—'
            : course.internal;
        final credits = (course.credits == null || course.credits!.isEmpty)
            ? '—'
            : course.credits!;

        return LiquidGlassSurface(
          borderRadius: 24,
          useBlur: false,
          rimOpacity: 0.22,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      course.name,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        letterSpacing: -0.2,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (course.code.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: p.accent.withValues(alpha: 0.14),
                        border: Border.all(
                          color: p.accent.withValues(alpha: 0.32),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        course.code,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 15,
                    color: p.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      teacher,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _CourseMetricTile(
                      label: 'Internal Marks',
                      value: internal,
                      palette: p,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _CourseMetricTile(
                      label: 'Credits',
                      value: credits,
                      palette: p,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final GlassPalette palette;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected
                ? (palette.isDark
                ? Colors.white.withValues(alpha: 0.15)
                : palette.accent.withValues(alpha: 0.14))
                : null,
            border: selected
                ? Border.all(
              color: palette.isDark
                  ? Colors.white.withValues(alpha: 0.20)
                  : palette.accent.withValues(alpha: 0.30),
              width: 0.9,
            )
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? palette.textPrimary : palette.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final GlassPalette palette;

  const _CourseMetricTile({
    required this.label,
    required this.value,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        color: palette.isDark
            ? Colors.white.withValues(alpha: 0.05)
            : palette.accent.withValues(alpha: 0.05),
        border: Border.all(
          color: palette.chipBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowingRing extends StatelessWidget {
  final double percent;
  final Color color;
  final double size;
  final double strokeWidth;
  final double fontSize;
  final GlassPalette palette;

  const _GlowingRing({
    required this.percent,
    required this.color,
    required this.size,
    required this.strokeWidth,
    required this.fontSize,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: (percent / 100.0).clamp(0.0, 1.0),
          color: color,
          strokeWidth: strokeWidth,
          trackColor: palette.isDark
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.black.withValues(alpha: 0.08),
        ),
        child: Center(
          child: Text(
            '${percent.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  final Color trackColor;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    final sweep = 2 * math.pi * progress;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
          old.color != color ||
          old.trackColor != trackColor;
}