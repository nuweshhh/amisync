class SubjectGrade {
  final String code;
  final String title;
  final String acu;
  final String grade;
  final String gp;
  final String cp;
  final String ecu;
  final String publishDate;

  const SubjectGrade({
    required this.code,
    required this.title,
    required this.acu,
    required this.grade,
    required this.gp,
    required this.cp,
    required this.ecu,
    required this.publishDate,
  });

  Map<String, dynamic> toJson() => {
    'code': code,
    'title': title,
    'acu': acu,
    'grade': grade,
    'gp': gp,
    'cp': cp,
    'ecu': ecu,
    'publishDate': publishDate,
  };

  factory SubjectGrade.fromJson(Map<String, dynamic> json) => SubjectGrade(
    code: (json['code'] ?? '').toString(),
    title: (json['title'] ?? '').toString(),
    acu: (json['acu'] ?? '').toString(),
    grade: (json['grade'] ?? '').toString(),
    gp: (json['gp'] ?? '').toString(),
    cp: (json['cp'] ?? '').toString(),
    ecu: (json['ecu'] ?? '').toString(),
    publishDate: (json['publishDate'] ?? '').toString(),
  );
}

class SemesterSummary {
  final int semester;
  final String sgpa;
  final String cgpa;
  final String backPapers;

  const SemesterSummary({
    required this.semester,
    required this.sgpa,
    required this.cgpa,
    required this.backPapers,
  });

  Map<String, dynamic> toJson() => {
    'semester': semester,
    'sgpa': sgpa,
    'cgpa': cgpa,
    'backPapers': backPapers,
  };

  factory SemesterSummary.fromJson(Map<String, dynamic> json) => SemesterSummary(
    semester: (json['semester'] as num?)?.toInt() ?? 0,
    sgpa: (json['sgpa'] ?? '').toString(),
    cgpa: (json['cgpa'] ?? '').toString(),
    backPapers: (json['backPapers'] ?? '0').toString(),
  );
}

class ExamResultData {
  final int semester;
  final String finalStatus;
  final List<SubjectGrade> subjects;
  final List<SemesterSummary> summaries;

  const ExamResultData({
    required this.semester,
    required this.finalStatus,
    required this.subjects,
    required this.summaries,
  });

  Map<String, dynamic> toJson() => {
    'semester': semester,
    'finalStatus': finalStatus,
    'subjects': subjects.map((s) => s.toJson()).toList(),
    'summaries': summaries.map((s) => s.toJson()).toList(),
  };

  factory ExamResultData.fromJson(Map<String, dynamic> json) {
    final rawSubjects = (json['subjects'] as List<dynamic>?) ?? [];
    final rawSummaries = (json['summaries'] as List<dynamic>?) ?? [];
    return ExamResultData(
      semester: (json['semester'] as num?)?.toInt() ?? 1,
      finalStatus: (json['finalStatus'] ?? '').toString(),
      subjects: rawSubjects
          .map((e) => SubjectGrade.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      summaries: rawSummaries
          .map((e) =>
          SemesterSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}