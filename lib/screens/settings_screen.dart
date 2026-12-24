import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/time_slots.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../services/widget_service.dart';
import '../theme/liquid_glass.dart';


class SettingsScreen extends StatefulWidget {
  final bool sessionExpired;
  final String syncLabel;
  final Future<void> Function() onOpenLogin;
  final Future<void> Function() onRefreshWidgets;
  final Future<void> Function() onClearCache;
  final Future<void> Function() onSignOut;

  const SettingsScreen({
    super.key,
    required this.sessionExpired,
    required this.syncLabel,
    required this.onOpenLogin,
    required this.onRefreshWidgets,
    required this.onClearCache,
    required this.onSignOut,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _cacheBytes = 0;
  bool _refreshingWidgets = false;
  bool _autoUpdate = true;
  bool _checkingUpdate = false;

  static const _bgPresets = <(String, String, List<Color>)>[
    ('midnight', 'Midnight', [Color(0xFF0D47A1), Color(0xFF283593)]),
    ('pure', 'Pure B/W', [Color(0xFF000000), Color(0xFFE2E8F0)]),
    ('violet', 'Violet', [Color(0xFF6D28D9), Color(0xFF9333EA)]),
    ('emerald', 'Emerald', [Color(0xFF059669), Color(0xFF0D9488)]),
    ('rose', 'Rose', [Color(0xFFBE185D), Color(0xFFD97706)]),
  ];

  @override
  void initState() {
    super.initState();
    _loadCacheSize();
    _loadUpdatePref();
  }

  Future<void> _loadCacheSize() async {
    final bytes = await AppSettings.getOfflineCacheBytes();
    if (mounted) setState(() => _cacheBytes = bytes);
  }

  Future<void> _loadUpdatePref() async {
    final enabled = await UpdateService.isAutoCheckEnabled();
    if (mounted) setState(() => _autoUpdate = enabled);
  }

  Future<void> _checkForUpdatesManually() async {
    setState(() => _checkingUpdate = true);
    final update = await UpdateService.checkForUpdate(manual: true);
    if (!mounted) return;
    setState(() => _checkingUpdate = false);

    if (update != null) {
      await UpdateService.showUpdateDialog(context, update);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You’re on the latest version'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  Future<void> _triggerWidgetRefresh() async {
    setState(() => _refreshingWidgets = true);
    await widget.onRefreshWidgets();
    if (mounted) {
      setState(() => _refreshingWidgets = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All home screen widgets refreshed'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handlePinWidget(String providerName, String label) async {
    final ok = await WidgetService.pinWidget(providerName);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Your launcher doesn’t support 1-tap pinning. Long-press your Home Screen → Widgets → AmiSync to add $label.',
          ),
        ),
      );
    }
  }

  Widget _widgetPinRow({
    required GlassPalette palette,
    required IconData icon,
    required String title,
    required String subtitle,
    required String providerName,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: palette.chipBg,
        border: Border.all(color: palette.chipBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: palette.accent),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _handlePinWidget(providerName, title),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: palette.accent.withValues(alpha: 0.16),
                border: Border.all(
                  color: palette.accent.withValues(alpha: 0.40),
                ),
              ),
              child: Text(
                'Add',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAction({
    required String title,
    required String body,
    required String actionLabel,
    required Future<void> Function() onConfirm,
  }) async {
    final p = GlassPalette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.modalBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(title, style: TextStyle(color: p.textPrimary)),
        content: Text(body, style: TextStyle(color: p.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onConfirm();
      await _loadCacheSize();
    }
  }

  Future<void> _openTimingsEditor() async {
    List<CollegeSlot> draft = List<CollegeSlot>.from(AppSettings.slots.value);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = GlassPalette.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> pickSlotTime(int idx, bool isStart) async {
              final currentMins =
              isStart ? draft[idx].startMinutes : draft[idx].endMinutes;
              final picked = await showTimePicker(
                context: ctx,
                initialTime: TimeOfDay(
                  hour: currentMins ~/ 60,
                  minute: currentMins % 60,
                ),
              );
              if (picked == null) return;
              final newMins = picked.hour * 60 + picked.minute;
              setModalState(() {
                draft[idx] = isStart
                    ? draft[idx].copyWith(startMinutes: newMins)
                    : draft[idx].copyWith(endMinutes: newMins);
              });
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.92,
              builder: (_, scrollCtrl) {
                return ClipRRect(
                  borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(30)),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      decoration: BoxDecoration(
                        color: p.modalBg,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(30)),
                        border: Border(
                          top: BorderSide(color: p.chipBorder, width: 1),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: p.textMuted.withValues(alpha: 0.4),
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                'Class & Lunch Timings',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  setModalState(() {
                                    draft = List<CollegeSlot>.from(
                                        CollegeSlot.standard);
                                  });
                                },
                                child: Text(
                                  'Reset Default',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: ListView.builder(
                              controller: scrollCtrl,
                              itemCount: draft.length,
                              itemBuilder: (_, i) {
                                final slot = draft[i];
                                int periodNum = 0;
                                for (int k = 0; k <= i; k++) {
                                  if (!draft[k].isLunch) periodNum++;
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: slot.isLunch
                                        ? const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.12)
                                        : p.chipBg,
                                    border: Border.all(
                                      color: slot.isLunch
                                          ? const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.35)
                                          : p.chipBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          slot.isLunch
                                              ? 'Lunch Break'
                                              : 'Period $periodNum',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: slot.isLunch
                                                ? (p.isDark
                                                ? const Color(0xFFFBBF24)
                                                : const Color(0xFFD97706))
                                                : p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      _TimeTapChip(
                                        label: slot.startLabel,
                                        palette: p,
                                        onTap: () => pickSlotTime(i, true),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        child: Text('–',
                                            style:
                                            TextStyle(color: p.textMuted)),
                                      ),
                                      _TimeTapChip(
                                        label: slot.endLabel,
                                        palette: p,
                                        onTap: () => pickSlotTime(i, false),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: GestureDetector(
                              onTap: () async {
                                await AppSettings.saveSlots(draft);
                                await widget.onRefreshWidgets();
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: Container(
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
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
                                    'Save Timings',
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
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Scaffold(
      backgroundColor: p.scaffoldBg,
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: LiquidGlassSurface(
                        borderRadius: 16,
                        blur: 14,
                        rimOpacity: 0.26,
                        padding: const EdgeInsets.all(10),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              // Settings Sections
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    // 1. APPEARANCE
                    _SectionHeader(title: 'Appearance', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                p.isDark
                                    ? Icons.dark_mode_rounded
                                    : Icons.light_mode_rounded,
                                size: 20,
                                color: p.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dark Mode',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      p.isDark
                                          ? 'Obsidian Liquid Glass'
                                          : 'Frosted Pearl Light Glass',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: p.isDark,
                                activeTrackColor: p.accent,
                                onChanged: (_) async {
                                  await ThemeController.toggle();
                                  await widget.onRefreshWidgets();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Background Gradient',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ValueListenableBuilder<String>(
                            valueListenable: AppSettings.bgTheme,
                            builder: (_, activePreset, __) {
                              return Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: _bgPresets.map((preset) {
                                  final (id, label, colors) = preset;
                                  final selected = activePreset == id;
                                  return GestureDetector(
                                    onTap: () => AppSettings.setBgTheme(id),
                                    child: Column(
                                      children: [
                                        AnimatedContainer(
                                          duration:
                                          const Duration(milliseconds: 200),
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: colors,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? p.accent
                                                  : p.chipBorder,
                                              width: selected ? 2.6 : 1.0,
                                            ),
                                          ),
                                          child: selected
                                              ? const Icon(
                                            Icons.check_rounded,
                                            size: 18,
                                            color: Colors.white,
                                          )
                                              : null,
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selected
                                                ? p.accent
                                                : p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // 2. ROUTINE & ATTENDANCE
                    _SectionHeader(title: 'Routine & Attendance', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ValueListenableBuilder<bool>(
                            valueListenable: AppSettings.showGaps,
                            builder: (_, showGaps, __) {
                              return Row(
                                children: [
                                  Icon(Icons.view_agenda_outlined,
                                      size: 20, color: p.accent),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Show Free Slots & Lunch Break',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          'Display gaps between classes in Routine',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: showGaps,
                                    activeTrackColor: p.accent,
                                    onChanged: (v) => AppSettings.setShowGaps(v),
                                  ),
                                ],
                              );
                            },
                          ),
                          Divider(color: p.chipBorder, height: 24),

                          // Custom Class Timings Editor trigger
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _openTimingsEditor,
                            child: Row(
                              children: [
                                Icon(Icons.schedule_rounded,
                                    size: 20, color: p.accent),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Custom Class Timings',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Edit period slots & lunch break times',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    color: p.textSecondary),
                              ],
                            ),
                          ),
                          Divider(color: p.chipBorder, height: 24),

                          // Attendance Target Threshold
                          Text(
                            'Attendance Target Threshold',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Shows how many classes you must attend to reach this goal',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ValueListenableBuilder<int>(
                            valueListenable: AppSettings.attendanceTarget,
                            builder: (_, target, __) {
                              return Row(
                                children: [75, 80, 85].map((pct) {
                                  final selected = target == pct;
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () =>
                                          AppSettings.setAttendanceTarget(pct),
                                      child: AnimatedContainer(
                                        duration:
                                        const Duration(milliseconds: 200),
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(14),
                                          color: selected
                                              ? p.accent.withValues(alpha: 0.20)
                                              : p.chipBg,
                                          border: Border.all(
                                            color: selected
                                                ? p.accent
                                                .withValues(alpha: 0.70)
                                                : p.chipBorder,
                                            width: 1,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '$pct%',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: selected
                                                  ? p.accent
                                                  : p.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // 3. HOME SCREEN WIDGETS
                  if (Platform.isAndroid) ...[
                    _SectionHeader(title: 'Home Screen Widgets', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add to Home Screen',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _widgetPinRow(
                            palette: p,
                            icon: Icons.view_agenda_rounded,
                            title: 'Daily Routine',
                            subtitle: 'Today’s classes & next period',
                            providerName: 'DailyRoutineWidgetProvider',
                          ),
                          _widgetPinRow(
                            palette: p,
                            icon: Icons.checklist_rounded,
                            title: 'Upcoming Deadlines',
                            subtitle: 'Offline tasks & reminders',
                            providerName: 'DeadlinesWidgetProvider',
                          ),
                          _widgetPinRow(
                            palette: p,
                            icon: Icons.calendar_view_week_rounded,
                            title: 'Weekly Timetable',
                            subtitle: 'Full week grid at a glance',
                            providerName: 'WeeklyRoutineWidgetProvider',
                          ),
                          Divider(color: p.chipBorder, height: 22),

                          Text(
                            'Widget Theme',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ValueListenableBuilder<String>(
                            valueListenable: AppSettings.widgetTheme,
                            builder: (_, wTheme, __) {
                              const opts = [
                                ('follow', 'Follow App'),
                                ('dark', 'Always Dark'),
                                ('transparent', 'Transparent'),
                              ];
                              return Row(
                                children: opts.map((opt) {
                                  final (id, label) = opt;
                                  final selected = wTheme == id;
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () async {
                                        await AppSettings.setWidgetTheme(id);
                                        await widget.onRefreshWidgets();
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                        const Duration(milliseconds: 200),
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 3),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(13),
                                          color: selected
                                              ? p.accent.withValues(alpha: 0.20)
                                              : p.chipBg,
                                          border: Border.all(
                                            color: selected
                                                ? p.accent
                                                .withValues(alpha: 0.70)
                                                : p.chipBorder,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: selected
                                                  ? p.accent
                                                  : p.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          ValueListenableBuilder<bool>(
                            valueListenable: AppSettings.includeSaturday,
                            builder: (_, includeSat, __) {
                              return Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Include Saturday in Weekly Table',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          'Always show Mon–Sat row in widget',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: includeSat,
                                    activeTrackColor: p.accent,
                                    onChanged: (v) async {
                                      await AppSettings.setIncludeSaturday(v);
                                      await widget.onRefreshWidgets();
                                    },
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: GestureDetector(
                              onTap: _refreshingWidgets
                                  ? null
                                  : _triggerWidgetRefresh,
                              child: Container(
                                padding:
                                const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: p.accent.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: p.accent.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_refreshingWidgets)
                                      SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: p.accent,
                                        ),
                                      )
                                    else
                                      Icon(Icons.widgets_rounded,
                                          size: 17, color: p.accent),
                                    const SizedBox(width: 8),
                                    Text(
                                      _refreshingWidgets
                                          ? 'Refreshing Widgets...'
                                          : 'Force Refresh All Widgets',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: p.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                    // 4. SESSION & ACCOUNT
                    _SectionHeader(title: 'Amizone Session', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.sessionExpired
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF22C55E),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.sessionExpired
                                      ? 'Session Expired'
                                      : 'Session Active',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  widget.syncLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              await widget.onOpenLogin();
                              await _loadCacheSize();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                color: p.accent.withValues(alpha: 0.16),
                                border: Border.all(
                                  color: p.accent.withValues(alpha: 0.40),
                                ),
                              ),
                              child: Text(
                                'Re-login',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 5. OFFLINE CACHE & PRIVACY CONTROLS
                    _SectionHeader(
                        title: 'Offline Cache & Privacy', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.storage_rounded,
                                  size: 20, color: p.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Cached Offline Data',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                _formatBytes(_cacheBytes),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _confirmAction(
                                    title: 'Clear Offline Cache?',
                                    body:
                                    'Clears cached timetable, courses, and results. Your Tasks and login session stay intact.',
                                    actionLabel: 'Clear Cache',
                                    onConfirm: widget.onClearCache,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: p.chipBg,
                                      border: Border.all(color: p.chipBorder),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Clear Offline Cache',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _confirmAction(
                                    title: 'Sign Out & Wipe Cookie?',
                                    body:
                                    'Removes your saved Amizone session cookie from this device.',
                                    actionLabel: 'Sign Out',
                                    onConfirm: () async {
                                      await widget.onSignOut();
                                      if (context.mounted) {
                                        Navigator.pop(context);
                                      }
                                    },
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: const Color(0xFFEF4444)
                                          .withValues(alpha: 0.14),
                                      border: Border.all(
                                        color: const Color(0xFFEF4444)
                                            .withValues(alpha: 0.40),
                                      ),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Sign Out & Wipe',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFEF4444),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 6. APP UPDATES
                  if (Platform.isAndroid) ...[
                    _SectionHeader(title: 'App Updates', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.system_update_rounded,
                                  size: 20, color: p.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Auto-check for Updates',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Notify on launch when a new GitHub release drops',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: _autoUpdate,
                                activeTrackColor: p.accent,
                                onChanged: (v) async {
                                  setState(() => _autoUpdate = v);
                                  await UpdateService.setAutoCheck(v);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: GestureDetector(
                              onTap: _checkingUpdate
                                  ? null
                                  : _checkForUpdatesManually,
                              child: Container(
                                padding:
                                const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: p.accent.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: p.accent.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_checkingUpdate)
                                      SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: p.accent,
                                        ),
                                      )
                                    else
                                      Icon(Icons.download_rounded,
                                          size: 17, color: p.accent),
                                    const SizedBox(width: 8),
                                    Text(
                                      _checkingUpdate
                                          ? 'Checking GitHub Releases...'
                                          : 'Check for Updates',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: p.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                    // 7. ABOUT & PRIVACY PLEDGE
                    _SectionHeader(title: 'About & Privacy Pledge', palette: p),
                    LiquidGlassSurface(
                      borderRadius: 24,
                      useBlur: false,
                      rimOpacity: 0.22,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.verified_user_rounded,
                                  size: 20, color: p.accent),
                              const SizedBox(width: 10),
                              Text(
                                'AmiSync · v1.1.0',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Direct official portal login only (s.amizone.net). Zero password storage, zero third-party servers, and 100% on-device offline caching.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final GlassPalette palette;
  const _SectionHeader({required this.title, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: palette.textMuted,
        ),
      ),
    );
  }
}

class _TimeTapChip extends StatelessWidget {
  final String label;
  final GlassPalette palette;
  final VoidCallback onTap;

  const _TimeTapChip({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: palette.accent.withValues(alpha: 0.14),
          border: Border.all(
            color: palette.accent.withValues(alpha: 0.35),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.accent,
          ),
        ),
      ),
    );
  }
}