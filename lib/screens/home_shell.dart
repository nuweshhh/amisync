import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course_item.dart';
import '../models/exam_result.dart';
import '../models/task_item.dart';
import '../services/amizone_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../services/widget_service.dart';
import '../theme/liquid_glass.dart';
import 'courses_tab.dart';
import 'results_tab.dart';
import 'security_login_screen.dart';
import 'settings_screen.dart';
import 'tasks_tab.dart';
import 'timetable_tab.dart';


class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _amizone = AmizoneService();
  final _storage = StorageService();

  int _tabIndex = 0;
  List<dynamic> _events = [];
  List<CourseItem> _courses = [];
  List<TaskItem> _tasks = [];
  ExamResultMap _examResults = {};
  int _selectedResultSem = 1;
  bool _isLoadingResult = false;

  DateTime? _lastSync;
  bool _isSyncing = false;
  bool _sessionExpired = false;
  bool _showWidgetTip = false;

  late DateTime _weekStart;

  static const _tabTitles = ['Schedule', 'Courses', 'Tasks', 'Results'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    if (Platform.isAndroid) {
      _loadWidgetTipState();
    }

    _loadOfflineThenSync();

    // Only check GitHub APK releases on Android
    if (Platform.isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final update = await UpdateService.checkForUpdate();
        if (update != null && mounted) {
          UpdateService.showUpdateDialog(context, update);
        }
      });
    }
  }

  Future<void> _loadWidgetTipState() async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed = prefs.getBool('widget_tip_dismissed') ?? false;
    if (!dismissed && mounted) {
      setState(() => _showWidgetTip = true);
    }
  }

  Future<void> _dismissWidgetTip() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('widget_tip_dismissed', true);
    if (mounted) {
      setState(() => _showWidgetTip = false);
    }
  }

  Future<void> _loadOfflineThenSync() async {
    final cookie = await _storage.getCookie();
    final cachedEvents = await _storage.getCachedTimetable();
    final cachedCourses = await _storage.getCachedCourses();
    final cachedTasks = await _storage.getTasks();
    final cachedResults = await _storage.getCachedExamResults();
    final lastSync = await _storage.getLastSync();

    if (mounted) {
      setState(() {
        _events = cachedEvents;
        _courses = cachedCourses;
        _tasks = cachedTasks;
        _examResults = cachedResults;
        if (cachedResults.isNotEmpty) {
          final keys = cachedResults.keys.toList()..sort();
          _selectedResultSem = keys.last;
        }
        _lastSync = lastSync;
      });
    }

    // Wait for first frame before rendering offscreen Android widget bitmaps
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetService.updateTimetableWidgets(_events);
      WidgetService.updateDeadlinesWidget(_tasks);
    });

    // First-time launch with no saved session or cache -> show Security Login screen
    if ((cookie == null || cookie.isEmpty) &&
        cachedEvents.isEmpty &&
        cachedCourses.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openLogin(isTimeout: false);
      });
      return;
    }

    await _syncAll();
  }

  Future<void> _syncAll() async {
    setState(() => _isSyncing = true);
    try {
      final weekEnd = _weekStart.add(const Duration(days: 7));
      final freshEvents = await _amizone.fetchTimetable(_weekStart, weekEnd);
      final freshCourses = await _amizone.fetchCourses();
      final lastSync = await _storage.getLastSync();
      if (mounted) {
        setState(() {
          _events = freshEvents;
          _courses = freshCourses;
          _lastSync = lastSync;
          _sessionExpired = false;
        });
      }
      await WidgetService.updateTimetableWidgets(_events);
      await WidgetService.updateDeadlinesWidget(_tasks);
    } on SessionExpiredException {
      if (mounted) setState(() => _sessionExpired = true);
    } catch (_) {
      // Offline fallback: still refresh home widgets from cache
      await WidgetService.updateTimetableWidgets(_events);
      await WidgetService.updateDeadlinesWidget(_tasks);
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _syncTimetableOnly() async {
    setState(() => _isSyncing = true);
    try {
      final weekEnd = _weekStart.add(const Duration(days: 7));
      final fresh = await _amizone.fetchTimetable(_weekStart, weekEnd);
      final lastSync = await _storage.getLastSync();
      if (mounted) {
        setState(() {
          _events = fresh;
          _lastSync = lastSync;
          _sessionExpired = false;
        });
      }
      await WidgetService.updateTimetableWidgets(_events);
    } on SessionExpiredException {
      if (mounted) setState(() => _sessionExpired = true);
    } catch (_) {
      // Offline fallback
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _openLogin({bool isTimeout = true}) async {
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SecurityLoginScreen(isTimeout: isTimeout),
      ),
    );
    if (loggedIn == true) {
      await _syncAll();
      if (_tabIndex == 3) {
        await _fetchSemesterResult(_selectedResultSem, force: true);
      }
    }
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          sessionExpired: _sessionExpired,
          syncLabel: _syncLabel(),
          onOpenLogin: () => _openLogin(isTimeout: _sessionExpired),
          onRefreshWidgets: () async {
            await WidgetService.updateTimetableWidgets(_events);
            await WidgetService.updateDeadlinesWidget(_tasks);
          },
          onClearCache: () async {
            await AppSettings.clearOfflineCache();
            if (mounted) {
              setState(() {
                _events = [];
                _courses = [];
                _examResults = {};
                _lastSync = null;
              });
            }
            await WidgetService.updateTimetableWidgets([]);
          },
          onSignOut: () async {
            await AppSettings.wipeSessionCookie();
            if (mounted) {
              setState(() => _sessionExpired = true);
            }
          },
        ),
      ),
    );
  }

  void _changeWeek(int deltaDays) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: deltaDays));
    });
    _syncTimetableOnly();
  }

  void _selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    setState(() {
      _weekStart = normalized.subtract(Duration(days: normalized.weekday - 1));
    });
    _syncTimetableOnly();
  }

  void _onTasksChanged(List<TaskItem> updated) {
    setState(() => _tasks = updated);
    _storage.saveTasks(updated);
    WidgetService.updateDeadlinesWidget(updated);
    NotificationService.syncAllTaskReminders(updated);
  }

  Future<void> _fetchSemesterResult(int sem, {bool force = false}) async {
    if (!force && _examResults.containsKey(sem)) {
      setState(() => _selectedResultSem = sem);
      return;
    }
    setState(() {
      _selectedResultSem = sem;
      _isLoadingResult = true;
    });
    try {
      final data = await _amizone.fetchExamResult(sem);
      final updated = ExamResultMap.from(_examResults);
      updated[sem] = data;
      final lastSync = await _storage.getLastSync();

      if (mounted) {
        setState(() {
          _examResults = updated;
          _lastSync = lastSync;
          _sessionExpired = false;
        });
      }

      if (sem == 1 && data.summaries.isNotEmpty && updated.length == 1) {
        final latestSem = data.summaries.last.semester;
        if (latestSem > 1) {
          await _fetchSemesterResult(latestSem, force: true);
        }
      }
    } on SessionExpiredException {
      if (mounted) setState(() => _sessionExpired = true);
    } catch (_) {
      // Offline fallback
    } finally {
      if (mounted) setState(() => _isLoadingResult = false);
    }
  }

  String _syncLabel() {
    if (_lastSync == null) return 'Not synced yet';
    final diff = DateTime.now().difference(_lastSync!);
    if (diff.inMinutes < 1) return 'Synced just now';
    if (diff.inHours < 1) return 'Synced ${diff.inMinutes}m ago';
    return 'Synced ${diff.inHours}h ago';
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tabs = [
      TimetableTab(
        events: _events,
        weekStart: _weekStart,
        onChangeWeek: _changeWeek,
        onSelectDate: _selectDate,
      ),
      CoursesTab(
        courses: _courses,
        timetableEvents: _events,
      ),
      TasksTab(
        tasks: _tasks,
        courses: _courses,
        onTasksChanged: _onTasksChanged,
      ),
      ResultsTab(
        resultsBySem: _examResults,
        selectedSem: _selectedResultSem,
        isLoading: _isLoadingResult,
        onSelectSemester: (sem) => _fetchSemesterResult(sem),
        onRefreshSemester: () =>
            _fetchSemesterResult(_selectedResultSem, force: true),
      ),
    ];

    final busy = _isSyncing || _isLoadingResult;

    return Scaffold(
      backgroundColor: p.scaffoldBg,
      body: AmbientBackground(
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Minimal Liquid Glass Top Header + Settings + Refresh
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tabTitles[_tabIndex],
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _syncLabel(),
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Settings Gear Button
                        GestureDetector(
                          onTap: _openSettings,
                          child: LiquidGlassSurface(
                            borderRadius: 18,
                            blur: 16,
                            rimOpacity: 0.28,
                            padding: const EdgeInsets.all(10),
                            child: Icon(
                              Icons.settings_rounded,
                              size: 19,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Refresh Button
                        GestureDetector(
                          onTap: busy
                              ? null
                              : () {
                            if (_tabIndex == 3) {
                              _fetchSemesterResult(
                                _selectedResultSem,
                                force: true,
                              );
                            } else {
                              _syncAll();
                            }
                          },
                          child: LiquidGlassSurface(
                            borderRadius: 18,
                            blur: 16,
                            rimOpacity: 0.28,
                            padding: const EdgeInsets.all(10),
                            child: busy
                                ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.accent,
                              ),
                            )
                                : Icon(
                              Icons.refresh_rounded,
                              size: 19,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Non-blocking Liquid Glass Session Expired Pill
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: _sessionExpired
                        ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: LiquidGlassSurface(
                        borderRadius: 18,
                        blur: 18,
                        tint: p.isDark
                            ? const Color(0x22FFB74D)
                            : const Color(0xCCFDF3E3),
                        rimOpacity: 0.30,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 17,
                              color: p.isDark
                                  ? const Color(0xFFFFCA7A)
                                  : const Color(0xFFB45309),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Session expired · Showing cached data',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.isDark
                                      ? const Color(0xFFFFE0B2)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _openLogin(isTimeout: true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.22),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.45),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  'Re-login',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: p.isDark
                                        ? const Color(0xFFFFE0B2)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),

                  // One-time dismissible Home Screen Widget discovery banner (Schedule tab only)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: (_tabIndex == 0 && _showWidgetTip && !_sessionExpired)
                        ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: LiquidGlassSurface(
                        borderRadius: 18,
                        blur: 18,
                        tint: p.isDark
                            ? const Color(0x1E7CC0FF)
                            : const Color(0xCCEAF3FF),
                        rimOpacity: 0.30,
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        child: Row(
                          children: [
                            Icon(
                              Icons.widgets_rounded,
                              size: 18,
                              color: p.accent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Home Screen Widgets available',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    'Pin Daily Routine, Deadlines & Weekly Table from Settings.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () async {
                                await _dismissWidgetTip();
                                if (mounted) _openSettings();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  color: p.accent.withValues(alpha: 0.18),
                                  border: Border.all(
                                    color:
                                    p.accent.withValues(alpha: 0.45),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: _dismissWidgetTip,
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),

                  // Active Tab Content
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: KeyedSubtree(
                        key: ValueKey(_tabIndex),
                        child: tabs[_tabIndex],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Floating iOS 26 Liquid Glass Bottom Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LiquidGlassNavBar(
                selectedIndex: _tabIndex,
                onTap: (i) {
                  setState(() => _tabIndex = i);
                  if (i == 3 && _examResults.isEmpty) {
                    _fetchSemesterResult(1, force: true);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}