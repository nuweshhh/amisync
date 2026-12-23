import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/time_slots.dart';

class AppSettings {
  static const _bgThemeKey = 'setting_bg_theme';
  static const _showGapsKey = 'setting_show_gaps';
  static const _attendanceTargetKey = 'setting_attendance_target';
  static const _widgetThemeKey = 'setting_widget_theme';
  static const _widgetSaturdayKey = 'setting_widget_saturday';
  static const _customSlotsKey = 'setting_custom_slots';

  // Background presets: 'midnight', 'pure', 'violet', 'emerald', 'rose'
  static final ValueNotifier<String> bgTheme = ValueNotifier('midnight');

  // Show Free Slots & Lunch Break on Routine page
  static final ValueNotifier<bool> showGaps = ValueNotifier(true);

  // Attendance target threshold: 75, 80, or 85
  static final ValueNotifier<int> attendanceTarget = ValueNotifier(75);

  // Widget theme: 'follow', 'dark', or 'transparent'
  static final ValueNotifier<String> widgetTheme = ValueNotifier('follow');



  // Always include Saturday column/row in Weekly Table widget
  static final ValueNotifier<bool> includeSaturday = ValueNotifier(false);

  // Active college class & lunch slots
  static final ValueNotifier<List<CollegeSlot>> slots =
  ValueNotifier(List<CollegeSlot>.from(CollegeSlot.standard));

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    bgTheme.value = prefs.getString(_bgThemeKey) ?? 'midnight';
    showGaps.value = prefs.getBool(_showGapsKey) ?? true;
    attendanceTarget.value = prefs.getInt(_attendanceTargetKey) ?? 75;
    widgetTheme.value = prefs.getString(_widgetThemeKey) ?? 'follow';
    includeSaturday.value = prefs.getBool(_widgetSaturdayKey) ?? false;

    final rawSlots = prefs.getString(_customSlotsKey);
    if (rawSlots != null && rawSlots.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSlots) as List<dynamic>;
        final parsed = decoded
            .map((e) =>
            CollegeSlot.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (parsed.isNotEmpty) {
          slots.value = parsed;
        }
      } catch (_) {
        slots.value = List<CollegeSlot>.from(CollegeSlot.standard);
      }
    }
  }

  static Future<void> setBgTheme(String value) async {
    bgTheme.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bgThemeKey, value);
  }

  static Future<void> setShowGaps(bool value) async {
    showGaps.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showGapsKey, value);
  }

  static Future<void> setAttendanceTarget(int value) async {
    attendanceTarget.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_attendanceTargetKey, value);
  }

  static Future<void> setWidgetTheme(String value) async {
    widgetTheme.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_widgetThemeKey, value);
  }

  static Future<void> setIncludeSaturday(bool value) async {
    includeSaturday.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_widgetSaturdayKey, value);
  }

  static Future<void> saveSlots(List<CollegeSlot> updated) async {
    final reindexed = List.generate(
      updated.length,
          (i) => updated[i].copyWith(index: i),
    );
    slots.value = reindexed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customSlotsKey,
      jsonEncode(reindexed.map((s) => s.toJson()).toList()),
    );
  }

  static Future<void> resetSlotsToDefault() async {
    slots.value = List<CollegeSlot>.from(CollegeSlot.standard);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_customSlotsKey);
  }

  /// Calculates total bytes used by offline cached timetable, courses & results.
  static Future<int> getOfflineCacheBytes() async {
    final prefs = await SharedPreferences.getInstance();
    const keys = [
      'cached_timetable',
      'cached_courses',
      'cached_exam_results',
      'last_sync',
    ];
    int bytes = 0;
    for (final k in keys) {
      final v = prefs.getString(k);
      if (v != null) bytes += utf8.encode(v).length;
    }
    return bytes;
  }

  /// Clears cached timetable, courses, and results (keeps local Tasks & Cookie).
  static Future<void> clearOfflineCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cached_timetable');
    await prefs.remove('cached_courses');
    await prefs.remove('cached_exam_results');
    await prefs.remove('last_sync');
  }

  /// Wipes the Amizone session cookie completely.
  static Future<void> wipeSessionCookie() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('amizone_cookie');
  }
}