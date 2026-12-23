import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;
import '../models/course_item.dart';
import 'storage_service.dart';
import '../models/exam_result.dart';

class SessionExpiredException implements Exception {}

class AmizoneService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://s.amizone.net',
    followRedirects: false,
    validateStatus: (status) => status != null && status < 400,
  ));
  final StorageService _storage = StorageService();

  Future<Options> _authOptions() async {
    final cookie = await _storage.getCookie();
    if (cookie == null || cookie.isEmpty) {
      throw SessionExpiredException();
    }
    return Options(headers: {
      'Cookie': cookie,
      'Referer': 'https://s.amizone.net/Home/',
      'X-Requested-With': 'XMLHttpRequest',
    });
  }

  bool _looksLoggedOut(int? statusCode, String rawHtml) {
    return statusCode == 302 ||
        rawHtml.contains('cf-turnstile') ||
        rawHtml.contains('LoginForm');
  }

  /// Fetches semester exam results via POST /Examination/Examination/ExaminationListSemWise
  Future<ExamResultData> fetchExamResult(int semester) async {
    final baseOpts = await _authOptions();
    final response = await _dio.post(
      '/Examination/Examination/ExaminationListSemWise',
      data: {'sem': semester.toString()},
      options: baseOpts.copyWith(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );

    final rawHtml = response.data?.toString() ?? '';
    if (_looksLoggedOut(response.statusCode, rawHtml)) {
      throw SessionExpiredException();
    }

    String clean(String text) =>
        text.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

    final doc = html_parser.parse(rawHtml);
    final tables = doc.querySelectorAll('#no-more-tables table');

    final List<SubjectGrade> subjects = [];
    final List<SemesterSummary> summaries = [];

    for (final table in tables) {
      final headers = table
          .querySelectorAll('thead th')
          .map((e) => clean(e.text).toLowerCase())
          .toList();

      if (headers.contains('course code')) {
        for (final row in table.querySelectorAll('tbody tr')) {
          final cells = row.querySelectorAll('td');
          if (cells.isEmpty) continue;

          String byTitle(String title) {
            for (final td in cells) {
              if ((td.attributes['data-title'] ?? '').toLowerCase() ==
                  title.toLowerCase()) {
                return clean(td.text);
              }
            }
            return '';
          }

          final code = byTitle('Course Code');
          final title = byTitle('Course Title');
          if (code.isEmpty && title.isEmpty) continue;

          subjects.add(SubjectGrade(
            code: code,
            title: title,
            acu: byTitle('ACU'),
            grade: byTitle('Go'),
            gp: byTitle('GP'),
            cp: byTitle('CP'),
            ecu: byTitle('ECU'),
            publishDate: byTitle('PublishDate'),
          ));
        }
      } else if (headers.contains('sgpa')) {
        for (final row in table.querySelectorAll('tbody tr')) {
          final cells = row.querySelectorAll('td');
          if (cells.isEmpty) continue;

          String byTitle(String title) {
            for (final td in cells) {
              if ((td.attributes['data-title'] ?? '').toLowerCase() ==
                  title.toLowerCase()) {
                return clean(td.text);
              }
            }
            return '';
          }

          final semNum = int.tryParse(byTitle('Semester'));
          if (semNum == null) continue;

          summaries.add(SemesterSummary(
            semester: semNum,
            sgpa: byTitle('SGPA'),
            cgpa: byTitle('CGPA'),
            backPapers: byTitle('Back Papers'),
          ));
        }
      }
    }

    final statusHeading = clean(doc.querySelector('.page-header h1')?.text ?? '');
    final result = ExamResultData(
      semester: semester,
      finalStatus: statusHeading,
      subjects: subjects,
      summaries: summaries,
    );

    if (subjects.isNotEmpty || summaries.isNotEmpty) {
      await _storage.saveExamResult(result);
    }
    return result;
  }

  /// Fetches classes for a date range and caches them locally.
  Future<List<dynamic>> fetchTimetable(DateTime start, DateTime end) async {
    final startStr =
        '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
    final endStr =
        '${end.year}-${end.month.toString().padLeft(2, '0')}-${end.day.toString().padLeft(2, '0')}';

    final response = await _dio.get(
      '/Calendar/home/GetDiaryEvents',
      queryParameters: {'start': startStr, 'end': endStr},
      options: await _authOptions(),
    );

    if (response.statusCode == 302 || response.data is! List) {
      throw SessionExpiredException();
    }

    final events = response.data as List<dynamic>;
    await _storage.saveTimetable(events);
    return events;
  }

  /// Scrapes MyCourses, then enriches each course with Credits (APW) and
  /// Teacher Names (My Faculty) before saving to offline cache.
  Future<List<CourseItem>> fetchCourses() async {
    final options = await _authOptions();
    final response = await _dio.get(
      '/Academics/MyCourses',
      queryParameters: {'X-Requested-With': 'XMLHttpRequest'},
      options: options,
    );

    final rawHtml = response.data?.toString() ?? '';
    if (_looksLoggedOut(response.statusCode, rawHtml)) {
      throw SessionExpiredException();
    }

    final document = html_parser.parse(rawHtml);
    final rows = document.querySelectorAll('table tbody tr');
    final List<CourseItem> baseCourses = [];
    final attndRegex = RegExp(r'(\d+)\s*/\s*(\d+)');

    for (final row in rows) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 7) continue;

      String cellText(int index, String dataTitle) {
        for (final cell in cells) {
          final title = (cell.attributes['data-title'] ?? '').toLowerCase();
          if (title.contains(dataTitle.toLowerCase())) {
            return cell.text.trim();
          }
        }
        return index < cells.length ? cells[index].text.trim() : '';
      }

      final code = cellText(0, 'course code');
      final name = cellText(1, 'course name');
      if (code.isEmpty && name.isEmpty) continue;

      final type = cellText(2, 'type');
      final attndRaw = cellText(6, 'attendance');
      final internalRaw = cellText(7, 'internal');

      int? attended;
      int? total;
      final match = attndRegex.firstMatch(attndRaw);
      if (match != null) {
        attended = int.tryParse(match.group(1)!);
        total = int.tryParse(match.group(2)!);
      }

      baseCourses.add(CourseItem(
        code: code,
        name: name,
        type: type,
        attended: attended,
        total: total,
        internal: internalRaw.replaceAll(RegExp(r'\s+'), ' ').trim(),
      ));
    }

    // Fetch APW credits & My Faculty in parallel (non-fatal if either fails)
    final creditsByCode = <String, String>{};
    final facultyByCode = <String, List<String>>{};
    await Future.wait([
      _populateCredits(options, creditsByCode),
      _populateFaculty(options, facultyByCode),
    ]);

    final enriched = baseCourses.map((c) {
      final key = c.code.trim().toUpperCase();
      final teachers = facultyByCode[key];
      return c.copyWith(
        credits: creditsByCode[key],
        faculty: (teachers != null && teachers.isNotEmpty)
            ? teachers.join(', ')
            : null,
      );
    }).toList();

    if (enriched.isNotEmpty) {
      await _storage.saveCourses(enriched);
    }
    return enriched;
  }

  /// Scrapes Credit Units from /Electives/NewCourseCoding?Areas=Electives
  Future<void> _populateCredits(
      Options options,
      Map<String, String> target,
      ) async {
    try {
      final response = await _dio.get(
        '/Electives/NewCourseCoding',
        queryParameters: {'Areas': 'Electives'},
        options: options,
      );
      final rawHtml = response.data?.toString() ?? '';
      if (_looksLoggedOut(response.statusCode, rawHtml)) return;

      final doc = html_parser.parse(rawHtml);
      for (final li in doc.querySelectorAll('ul.course-list li')) {
        final boldText = li.querySelector('label b')?.text.trim() ?? '';
        if (!boldText.contains('-')) continue;
        final code = boldText.split('-').first.trim().toUpperCase();
        if (code.isEmpty) continue;

        String? rawCredit;
        for (final input in li.querySelectorAll('input')) {
          final nameAttr = input.attributes['name'] ?? '';
          if (nameAttr.endsWith('.TotalCreditUnit')) {
            rawCredit = input.attributes['value']?.trim();
            break;
          }
        }

        if (rawCredit != null && rawCredit.isNotEmpty) {
          final parsed = double.tryParse(rawCredit);
          if (parsed != null) {
            target[code] = parsed == parsed.roundToDouble()
                ? parsed.toInt().toString()
                : parsed.toString();
          } else {
            target[code] = rawCredit;
          }
        }
      }
    } catch (_) {
      // Keep base courses working even if APW is closed/unavailable
    }
  }

  /// Scrapes Faculty Names from /FacultyFeeback/FacultyFeedback
  Future<void> _populateFaculty(
      Options options,
      Map<String, List<String>> target,
      ) async {
    try {
      final response = await _dio.get(
        '/FacultyFeeback/FacultyFeedback',
        queryParameters: {'X-Requested-With': 'XMLHttpRequest'},
        options: options,
      );
      final rawHtml = response.data?.toString() ?? '';
      if (_looksLoggedOut(response.statusCode, rawHtml)) return;

      final doc = html_parser.parse(rawHtml);
      for (final li in doc.querySelectorAll('ul.timeline > li')) {
        final rawCode = li.querySelector('.date')?.text ?? '';
        final code =
        rawCode.replaceAll('[', '').replaceAll(']', '').trim().toUpperCase();
        final rawName = li.querySelector('.faculty-name')?.text ?? '';
        final name = rawName.replaceAll(RegExp(r'\s+'), ' ').trim();

        if (code.isNotEmpty && name.isNotEmpty) {
          final list = target.putIfAbsent(code, () => []);
          if (!list.contains(name)) {
            list.add(name);
          }
        }
      }
    } catch (_) {
      // Non-fatal fallback
    }
  }
}