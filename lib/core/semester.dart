import 'package:cloud_firestore/cloud_firestore.dart';

/// Tahap pengajian, dikesan dari huruf pertama no. matrik:
/// D = Degree, E = Diploma.
enum StudyLevel { degree, diploma }

StudyLevel studyLevelOf(String emailOrMatric) {
  final first = emailOrMatric.trim().toUpperCase();
  return first.startsWith('E') ? StudyLevel.diploma : StudyLevel.degree;
}

extension StudyLevelName on StudyLevel {
  String get label => this == StudyLevel.diploma ? 'Diploma' : 'Degree';
  String get key => name;
}

StudyLevel studyLevelFromKey(String? key) =>
    key == 'diploma' ? StudyLevel.diploma : StudyLevel.degree;

/// Rekod "Start New Semester" yang admin tekan. Disimpan dalam collection
/// `semesters`. Satu semester tamat bila semester seterusnya untuk tahap
/// yang sama dimulakan.
class SemesterRecord {
  final String id;
  final StudyLevel level;
  final int number;
  final int startYear;
  final DateTime startAt;
  final DateTime? createdAt;

  const SemesterRecord({
    required this.id,
    required this.level,
    required this.number,
    required this.startYear,
    required this.startAt,
    this.createdAt,
  });

  factory SemesterRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final start = (d['startAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    return SemesterRecord(
      id: doc.id,
      level: studyLevelFromKey(d['level'] as String?),
      number: (d['number'] as num?)?.toInt() ?? 1,
      startYear: (d['startYear'] as num?)?.toInt() ?? start.year,
      startAt: start,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  String get label => 'Semester $number $startYear/${startYear + 1}';

  /// Undo hanya dibenarkan dalam masa 24 jam selepas dimulakan.
  bool get canUndo {
    final at = createdAt ?? startAt;
    return DateTime.now().difference(at) < const Duration(hours: 24);
  }
}

/// Satu semester, contohnya "Semester 1 2026/2027".
class Semester implements Comparable<Semester> {
  /// 1 atau 2.
  final int number;

  /// Tahun pertama sesi akademik, contohnya 2026 untuk 2026/2027.
  final int startYear;

  final StudyLevel level;

  /// Tarikh mula, dan tarikh tamat (null kalau masih berjalan).
  final DateTime start;
  final DateTime? end;

  /// True kalau datang dari rekod admin, false kalau dari kalendar sandaran.
  final bool fromRecord;

  const Semester({
    required this.number,
    required this.startYear,
    required this.level,
    required this.start,
    this.end,
    this.fromRecord = false,
  });

  String get session => '$startYear/${startYear + 1}';
  String get label => 'Semester $number $session';
  String get fileTag => 'Sem${number}_$startYear-${startYear + 1}';

  bool contains(DateTime d) =>
      !d.isBefore(start) && (end == null || d.isBefore(end!));

  bool get isCurrent => contains(DateTime.now());

  /// Semester yang sepatutnya selepas ini.
  (int, int) get next => number == 1 ? (2, startYear) : (1, startYear + 1);

  /// Terbaru dulu.
  @override
  int compareTo(Semester other) {
    final y = other.startYear.compareTo(startYear);
    return y != 0 ? y : other.number.compareTo(number);
  }

  /// Sama kalau nombor, sesi dan tahap sama, walaupun tarikh berbeza.
  @override
  bool operator ==(Object other) =>
      other is Semester &&
          other.number == number &&
          other.startYear == startYear &&
          other.level == level;

  @override
  int get hashCode => Object.hash(number, startYear, level);
}

/// Garis masa semester satu tahap pengajian.
///
/// Selepas rekod pertama admin, semester ikut rekod. Sebelum itu (data lama),
/// sistem guna kalendar bulan UPSI sebagai sandaran:
///   Degree:  Sem 1 Sep hingga Jan, Sem 2 Feb hingga Jun
///   Diploma: Sem 1 Jun hingga Okt, Sem 2 Nov hingga Mac
/// Bulan cuti dikira dalam Semester 1 seterusnya.
class SemesterTimeline {
  final StudyLevel level;

  /// Rekod tahap ini, lama ke baru.
  final List<SemesterRecord> records;

  SemesterTimeline(this.level, Iterable<SemesterRecord> all)
      : records = all.where((r) => r.level == level).toList()
    ..sort((a, b) => a.startAt.compareTo(b.startAt));

  SemesterRecord? get latest => records.isEmpty ? null : records.last;

  Semester of(DateTime d) {
    for (var i = records.length - 1; i >= 0; i--) {
      final r = records[i];
      if (!d.isBefore(r.startAt)) {
        return Semester(
          number: r.number,
          startYear: r.startYear,
          level: level,
          start: r.startAt,
          end: i + 1 < records.length ? records[i + 1].startAt : null,
          fromRecord: true,
        );
      }
    }
    return _fallback(d);
  }

  Semester get current => of(DateTime.now());

  Semester _fallback(DateTime d) {
    // Bulan mula Sem 1, panjang Sem 1 dan Sem 2 (bulan)
    final sem1Start = level == StudyLevel.diploma ? 6 : 9;
    const sem1Len = 5;
    const sem2Len = 5;
    const breakLen = 12 - sem1Len - sem2Len;

    final offset = (d.month - sem1Start + 12) % 12;
    var year = d.month >= sem1Start ? d.year : d.year - 1;
    var number = 1;
    if (offset < sem1Len) {
      number = 1;
    } else if (offset < sem1Len + sem2Len) {
      number = 2;
    } else {
      // Cuti semester: masuk Semester 1 sesi seterusnya
      year += 1;
    }
    final start = number == 1
        ? DateTime(year, sem1Start - breakLen)
        : DateTime(year, sem1Start + sem1Len);
    var end = number == 1
        ? DateTime(year, sem1Start + sem1Len)
        : DateTime(year, sem1Start + sem1Len + sem2Len);

    // Jangan bertindih dengan rekod pertama admin
    final first = records.isEmpty ? null : records.first.startAt;
    if (first != null && first.isBefore(end)) end = first;

    return Semester(
      number: number,
      startYear: year,
      level: level,
      start: start,
      end: end,
    );
  }
}