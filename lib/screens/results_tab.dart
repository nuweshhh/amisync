import 'package:flutter/material.dart';
import '../models/exam_result.dart';
import '../theme/liquid_glass.dart';

class ResultsTab extends StatefulWidget {
  final Map<int, ExamResultData> resultsBySem;
  final int selectedSem;
  final bool isLoading;
  final ValueChanged<int> onSelectSemester;
  final VoidCallback onRefreshSemester;

  const ResultsTab({
    super.key,
    required this.resultsBySem,
    required this.selectedSem,
    required this.isLoading,
    required this.onSelectSemester,
    required this.onRefreshSemester,
  });

  @override
  State<ResultsTab> createState() => _ResultsTabState();
}

class _ResultsTabState extends State<ResultsTab> {
  bool _showBreakdown = false;

  Color _gradeColor(String grade, GlassPalette p) {
    final g = grade.trim().toUpperCase();
    if (g == 'A+' || g == 'A' || g == 'A-') {
      return p.isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A);
    }
    if (g == 'B+' || g == 'B') return p.accent;
    if (g == 'B-' || g == 'C+' || g == 'C') {
      return p.isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    }
    return p.isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
  }

  List<SemesterSummary> _latestSummaries() {
    for (final data in widget.resultsBySem.values) {
      if (data.summaries.isNotEmpty) return data.summaries;
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final currentData = widget.resultsBySem[widget.selectedSem];
    final summaries = _latestSummaries();

    if (widget.resultsBySem.isEmpty && !widget.isLoading) {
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
                Icon(Icons.school_rounded, size: 36, color: p.accent),
                const SizedBox(height: 12),
                Text(
                  'No Exam Results Cached',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fetch your semester results once and they stay available offline.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: widget.onRefreshSemester,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: p.isDark
                            ? const [Color(0xFF8CC4FF), Color(0xFF5A9DF2)]
                            : const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                      ),
                    ),
                    child: Text(
                      'Load Results',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.isDark
                            ? const Color(0xFF060C18)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final semNumbers = summaries.isNotEmpty
        ? summaries.map((s) => s.semester).toList()
        : (widget.resultsBySem.keys.toList()..sort());
    if (semNumbers.isEmpty) semNumbers.add(widget.selectedSem);

    String latestCgpa = '—';
    for (final s in summaries.reversed) {
      if (s.cgpa.isNotEmpty) {
        latestCgpa = s.cgpa;
        break;
      }
    }
    String selectedSgpa = '—';
    for (final s in summaries) {
      if (s.semester == widget.selectedSem && s.sgpa.isNotEmpty) {
        selectedSgpa = s.sgpa;
        break;
      }
    }

    final sgpaAccent =
    p.isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 115),
      children: [
        // Performance Hero Card
        LiquidGlassSurface(
          borderRadius: 26,
          blur: 18,
          rimOpacity: 0.28,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _GpaMetric(
                      label: 'Cumulative CGPA',
                      value: latestCgpa,
                      accent: p.accent,
                      palette: p,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    color: p.chipBorder,
                  ),
                  Expanded(
                    child: _GpaMetric(
                      label: 'Sem ${widget.selectedSem} SGPA',
                      value: selectedSgpa,
                      accent: sgpaAccent,
                      palette: p,
                    ),
                  ),
                ],
              ),
              if (summaries.isNotEmpty) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _showBreakdown = !_showBreakdown),
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: p.chipBg,
                      border: Border.all(color: p.chipBorder, width: 0.7),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _showBreakdown
                              ? 'Hide Semester History'
                              : 'View Semester History',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: _showBreakdown ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: _showBreakdown
                      ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('Sem',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.textMuted)),
                            ),
                            Expanded(
                              child: Text('SGPA',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.textMuted)),
                            ),
                            Expanded(
                              child: Text('CGPA',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.textMuted)),
                            ),
                            Expanded(
                              child: Text('Back',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.textMuted)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ...summaries.map((s) {
                          final hasBack = s.backPapers.isNotEmpty &&
                              s.backPapers != '0';
                          return Padding(
                            padding:
                            const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('Sem ${s.semester}',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary)),
                                ),
                                Expanded(
                                  child: Text(
                                      s.sgpa.isEmpty ? '—' : s.sgpa,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: p.textSecondary)),
                                ),
                                Expanded(
                                  child: Text(
                                      s.cgpa.isEmpty ? '—' : s.cgpa,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: p.accent)),
                                ),
                                Expanded(
                                  child: Text(
                                    s.backPapers.isEmpty
                                        ? '0'
                                        : s.backPapers,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: hasBack
                                          ? const Color(0xFFEF4444)
                                          : p.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),

        // Semester Selector Pills
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: semNumbers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final sem = semNumbers[index];
              final isSelected = sem == widget.selectedSem;
              final isCached = widget.resultsBySem.containsKey(sem);

              return GestureDetector(
                onTap: () => widget.onSelectSemester(sem),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: isSelected
                        ? LinearGradient(
                      colors: p.isDark
                          ? const [Color(0xFF9AC9FF), Color(0xFF69A7F5)]
                          : const [Color(0xFF3B82F6), Color(0xFF2563EB)],
                    )
                        : null,
                    color: isSelected ? null : p.cardTint,
                    border: Border.all(
                      color: isSelected ? Colors.transparent : p.chipBorder,
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Sem $sem',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? (p.isDark
                              ? const Color(0xFF060C18)
                              : Colors.white)
                              : p.textPrimary,
                        ),
                      ),
                      if (isCached && !isSelected) ...[
                        const SizedBox(width: 5),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: sgpaAccent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        if (widget.isLoading && currentData == null)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: CircularProgressIndicator(color: p.accent),
            ),
          )
        else if (currentData == null || currentData.subjects.isEmpty)
          LiquidGlassSurface(
            borderRadius: 22,
            useBlur: false,
            rimOpacity: 0.20,
            padding: const EdgeInsets.all(22),
            child: Center(
              child: Text(
                'No subject grades available for this semester yet.',
                style: TextStyle(
                  fontSize: 13,
                  color: p.textSecondary,
                ),
              ),
            ),
          )
        else
          ...currentData.subjects.map((sub) {
            final gColor = _gradeColor(sub.grade, p);
            return LiquidGlassSurface(
              borderRadius: 22,
              useBlur: false,
              rimOpacity: 0.20,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.title,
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
                          '${sub.code}  ·  ${sub.acu} Credits  ·  GP ${sub.gp}/10',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: ShapeDecoration(
                      color: gColor.withValues(alpha: 0.14),
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                        side: BorderSide(
                          color: gColor.withValues(alpha: 0.45),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        sub.grade.isEmpty ? '—' : sub.grade,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: gColor,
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
  }
}

class _GpaMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final GlassPalette palette;

  const _GpaMetric({
    required this.label,
    required this.value,
    required this.accent,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: accent,
          ),
        ),
      ],
    );
  }
}