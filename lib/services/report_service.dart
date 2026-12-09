import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/formatters.dart';
import '../core/semester.dart';
import '../models/registration_model.dart';
import 'config_service.dart';
import 'discipline_service.dart';
import 'event_service.dart';
import 'semester_service.dart';

/// Maklumat student yang dicetak dalam laporan.
class ReportStudent {
  final String uid;
  final String name;
  final String email;

  const ReportStudent({
    required this.uid,
    required this.name,
    required this.email,
  });

  String get matricNo => email.split('@').first.toUpperCase();

  /// D = Degree, E = Diploma.
  StudyLevel get level => studyLevelOf(matricNo);
}

/// Ringkasan satu semester untuk senarai (tanpa jana PDF).
class SemesterSummary {
  final Semester semester;
  final int eventsAttended;
  final int points;

  const SemesterSummary(this.semester, this.eventsAttended, this.points);
}

/// Jana laporan MyChamp setiap semester dalam bentuk PDF, terus dalam phone.
/// Tiada server diperlukan. PDF dikongsi melalui share sheet (simpan ke
/// Files, WhatsApp, email dan lain-lain).
class ReportService {
  ReportService._();
  static final ReportService instance = ReportService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Kumpul semester dari senarai pendaftaran, ikut tahap pengajian
  /// student (Degree atau Diploma). Semester semasa sentiasa ada.
  static List<SemesterSummary> summarise(
      List<RegistrationModel> regs, {
        required ReportStudent student,
        required List<SemesterRecord> records,
      }) {
    final timeline = SemesterTimeline(student.level, records);
    final attended = <Semester, int>{};
    final points = <Semester, int>{};
    final all = <Semester, Semester>{};
    void keep(Semester s) {
      // Utamakan versi dari rekod admin supaya tarikh mula tepat
      final old = all[s];
      if (old == null || (!old.fromRecord && s.fromRecord)) all[s] = s;
    }

    keep(timeline.current);
    for (final r in regs) {
      final sem = timeline.of(r.eventStartAt);
      keep(sem);
      if (r.isCheckedIn) {
        attended[sem] = (attended[sem] ?? 0) + 1;
        points[sem] = (points[sem] ?? 0) + (r.pointsAwarded ?? 0);
      }
    }
    final list = all.values.toList()..sort();
    return [
      for (final s in list) SemesterSummary(s, attended[s] ?? 0, points[s] ?? 0),
    ];
  }

  /// Jana dan kongsi PDF laporan satu semester.
  Future<void> shareReport({
    required ReportStudent student,
    required Semester semester,
  }) async {
    try {
      final bytes = await _build(student, semester);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'MyChamp_${student.matricNo}_${semester.fileTag}.pdf',
      );
    } on FirebaseException catch (e) {
      throw EventException('Could not load the report data (${e.code}).');
    } on EventException {
      rethrow;
    } catch (e) {
      debugPrint('[MyChamp] Report failed: $e');
      throw const EventException('Could not create the report. Please try again.');
    }
  }

  Future<Uint8List> _build(ReportStudent student, Semester semester) async {
    // Garis masa semester ikut tahap student
    final timeline = SemesterTimeline(
      student.level,
      await SemesterService.instance.fetchAll(),
    );
    bool inSemester(DateTime d) => timeline.of(d) == semester;

    // Data: kehadiran dalam semester ni dan pelarasan points
    final regSnap = await _db
        .collection('registrations')
        .where('uid', isEqualTo: student.uid)
        .get();
    final attended = regSnap.docs
        .map(RegistrationModel.fromDoc)
        .where((r) => r.isCheckedIn && inSemester(r.eventStartAt))
        .toList()
      ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));

    final adjSnap = await _db
        .collection('users')
        .doc(student.uid)
        .collection('pointAdjustments')
        .get();
    final adjustments = adjSnap.docs
        .map(PointAdjustment.fromDoc)
        .where((a) => a.createdAt != null && inSemester(a.createdAt!))
        .toList()
      ..sort((a, b) => a.createdAt!.compareTo(b.createdAt!));

    final eventPoints =
    attended.fold<int>(0, (acc, r) => acc + (r.pointsAwarded ?? 0));
    final adjPoints = adjustments.fold<int>(0, (acc, a) => acc + a.delta);
    final total = eventPoints + adjPoints;
    // Baca terus supaya nilai tepat walaupun app student tak dengar config
    var target = ConfigService.instance.current.mychampTarget;
    try {
      final config = await _db.collection('config').doc('app').get();
      target = SystemSettings.fromMap(config.data()).mychampTarget;
    } catch (_) {}

    // Font Inter supaya sama dengan app. Kalau tiada internet, guna font asas.
    pw.ThemeData theme;
    try {
      theme = pw.ThemeData.withFont(
        base: await PdfGoogleFonts.interRegular(),
        bold: await PdfGoogleFonts.interBold(),
      );
    } catch (_) {
      theme = pw.ThemeData();
    }

    const navy = PdfColor.fromInt(0xFF1B3F94);
    const cream = PdfColor.fromInt(0xFFE6DD8F);
    const grey = PdfColor.fromInt(0xFF6B6B6B);
    const light = PdfColor.fromInt(0xFFEEEDEC);

    final doc = pw.Document(
      title: 'MyChamp Report ${semester.label}',
      author: 'MyChamp+',
    );

    pw.Widget infoRow(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 90,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 10, color: grey),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    pw.Widget statBox(String value, String label) => pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 10),
        decoration: pw.BoxDecoration(
          color: light,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 2),
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: grey)),
          ],
        ),
      ),
    );

    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Text(
            'MyChamp+  ·  ${student.name}  ·  ${semester.label}',
            style: const pw.TextStyle(fontSize: 8, color: grey),
          ),
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated by MyChamp+ on ${Fmt.date(DateTime.now())}, '
                  '${Fmt.time(DateTime.now())}. Not an official university transcript.',
              style: const pw.TextStyle(fontSize: 7.5, color: grey),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 7.5, color: grey),
            ),
          ],
        ),
        build: (context) => [
          // Kepala
          pw.Container(
            padding: const pw.EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: pw.BoxDecoration(
              color: cream,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'MyChamp+',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Semester Participation Report',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Text(
                  semester.label,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: navy,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          infoRow('Name', student.name),
          infoRow('Matric No.', student.matricNo),
          infoRow('Email', student.email),
          infoRow('Programme', student.level.label),
          infoRow(
            'Period',
            semester.end == null
                ? '${Fmt.date(semester.start)} to present'
                : '${Fmt.date(semester.start)} to '
                '${Fmt.date(semester.end!.subtract(const Duration(days: 1)))}',
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              statBox('${attended.length}', 'Events Attended'),
              pw.SizedBox(width: 10),
              statBox('$total', 'MyChamp Points'),
              if (semester.isCurrent) ...[
                pw.SizedBox(width: 10),
                statBox('$total / $target', 'Semester Target'),
              ],
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Events Attended',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (attended.isEmpty)
            pw.Text(
              'No events attended in this semester.',
              style: const pw.TextStyle(fontSize: 10, color: grey),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: ['No.', 'Date', 'Event', 'Venue', 'Points'],
              data: [
                for (var i = 0; i < attended.length; i++)
                  [
                    '${i + 1}',
                    Fmt.dateCompact(attended[i].eventStartAt),
                    attended[i].eventTitle,
                    attended[i].eventVenue,
                    '${attended[i].pointsAwarded ?? 0}',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: navy),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              rowDecoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: light, width: 0.8),
                ),
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(28),
                1: const pw.FixedColumnWidth(70),
                2: const pw.FlexColumnWidth(3),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FixedColumnWidth(44),
              },
              cellAlignments: {
                0: pw.Alignment.center,
                4: pw.Alignment.center,
              },
              headerAlignments: {
                0: pw.Alignment.center,
                4: pw.Alignment.center,
              },
              cellPadding:
              const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            ),
          if (adjustments.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Point Adjustments',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Reason', 'Points'],
              data: [
                for (final a in adjustments)
                  [
                    Fmt.dateCompact(a.createdAt!),
                    a.reason,
                    '${a.delta > 0 ? '+' : ''}${a.delta}',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: navy),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              columnWidths: {
                0: const pw.FixedColumnWidth(70),
                1: const pw.FlexColumnWidth(4),
                2: const pw.FixedColumnWidth(44),
              },
              cellAlignments: {2: pw.Alignment.center},
              headerAlignments: {2: pw.Alignment.center},
              cellPadding:
              const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            ),
          ],
          pw.SizedBox(height: 20),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: light),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Total MyChamp points for ${semester.label}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  '$total pts',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }
}