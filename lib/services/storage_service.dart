import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course_item.dart';
import '../models/exam_result.dart';
import '../models/task_item.dart';

typedef ExamResultMap = Map<int, ExamResultData>;

class StorageService {
  static const _cookieKey = 'amizone_cookie';
  static const _timetableKey = 'cached_timetable';
  static const _coursesKey = 'cached_courses';
  static const _tasksKey = 'local_tasks';
  static const _resultsKey = 'cached_exam_results';
  static const _lastSyncKey = 'last_sync';

  Future<String?> getCookie() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cookieKey);
  }

  Future<void> saveTimetable(List<dynamic> events) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_timetableKey, jsonEncode(events));
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<List<dynamic>> getCachedTimetable() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_timetableKey);
    if (raw == null) return [];
    return jsonDecode(raw) as List<dynamic>;
  }

  Future<void> saveCourses(List<CourseItem> courses) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = courses.map((c) => c.toJson()).toList();
    await prefs.setString(_coursesKey, jsonEncode(encoded));
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<List<CourseItem>> getCachedCourses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_coursesKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CourseItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveTasks(List<TaskItem> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = tasks.map((t) => t.toJson()).toList();
    await prefs.setString(_tasksKey, jsonEncode(encoded));
  }

  Future<List<TaskItem>> getTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tasksKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveExamResult(ExamResultData result) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getCachedExamResults();
    existing[result.semester] = result;
    final encoded = <String, dynamic>{};
    existing.forEach((sem, data) {
      encoded[sem.toString()] = data.toJson();
    });
    await prefs.setString(_resultsKey, jsonEncode(encoded));
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<ExamResultMap> getCachedExamResults() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_resultsKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final results = <int, ExamResultData>{};
    decoded.forEach((key, value) {
      final sem = int.tryParse(key);
      if (sem != null && value is Map) {
        results[sem] =
            ExamResultData.fromJson(Map<String, dynamic>.from(value));
      }
    });
    return results;
  }

  Future<DateTime?> getLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    return raw != null ? DateTime.tryParse(raw) : null;
  }
}