import 'package:cloud_firestore/cloud_firestore.dart';

import 'config_service.dart';

enum StudentSort { pointsHigh, pointsLow, nameAZ }

enum PointsFilter { all, none, belowTarget, reachedTarget }

class StudentSummary {
  final String uid;
  final String name;
  final String email;
  final int points;
  final int eventsAttended;
  final String? photoUrl;
  final String role;

  /// Akaun digantung: tak boleh daftar event baru.
  final bool suspended;
  final String? suspendReason;
  final DateTime? suspendedAt;

  const StudentSummary({
    required this.uid,
    required this.name,
    required this.email,
    required this.points,
    required this.eventsAttended,
    required this.photoUrl,
    required this.role,
    this.suspended = false,
    this.suspendReason,
    this.suspendedAt,
  });

  factory StudentSummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final email = (d['email'] as String?) ?? '';
    return StudentSummary(
      uid: doc.id,
      name: (d['name'] as String?) ?? email.split('@').first,
      email: email,
      points: (d['points'] as num?)?.toInt() ?? 0,
      eventsAttended: (d['eventsAttended'] as num?)?.toInt() ?? 0,
      photoUrl: d['photoUrl'] as String?,
      role: (d['role'] as String?) ?? 'student',
      suspended: (d['suspended'] as bool?) ?? false,
      suspendReason: d['suspendReason'] as String?,
      suspendedAt: d['suspendedAt'] is Timestamp
          ? (d['suspendedAt'] as Timestamp).toDate()
          : null,
    );
  }

  String get matricNo => email.split('@').first.toUpperCase();

  /// D20231106418 jadi 2023
  int? get intakeYear {
    final m = RegExp(r'^D(\d{4})').firstMatch(matricNo);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  bool get isStudent => role == 'student';
}

class StudentPage {
  final List<StudentSummary> items;
  final DocumentSnapshot<Map<String, dynamic>>? last;
  final bool hasMore;

  const StudentPage(this.items, this.last, this.hasMore);
}

/// Senarai student untuk admin, dengan paging supaya tak muat ribuan rekod
/// sekali gus. Semua query guna satu medan sahaja, jadi tak perlu
/// composite index dalam Firestore.
class StudentAdminService {
  StudentAdminService._();
  static final StudentAdminService instance = StudentAdminService._();

  static const int pageSize = 25;

  final CollectionReference<Map<String, dynamic>> _users =
  FirebaseFirestore.instance.collection('users');

  Future<StudentPage> fetch({
    String search = '',
    int? intakeYear,
    PointsFilter filter = PointsFilter.all,
    StudentSort sort = StudentSort.pointsHigh,
    DocumentSnapshot<Map<String, dynamic>>? after,
  }) async {
    var query = _buildQuery(search, intakeYear, filter, sort);
    if (after != null) query = query.startAfterDocument(after);
    final snap = await query.limit(pageSize).get();

    final target = ConfigService.instance.current.mychampTarget;
    final usedServerFilter = search.trim().length < 2 && intakeYear == null;

    final items = snap.docs
        .map(StudentSummary.fromDoc)
        .where((s) => s.isStudent)
        .where((s) {
      // Bila query utama ialah carian atau tahun, tapis points dalam app
      if (usedServerFilter) return true;
      return switch (filter) {
        PointsFilter.all => true,
        PointsFilter.none => s.points == 0,
        PointsFilter.belowTarget => s.points < target,
        PointsFilter.reachedTarget => s.points >= target,
      };
    })
        .where((s) => intakeYear == null || s.intakeYear == intakeYear)
        .toList();

    return StudentPage(
      items,
      snap.docs.isEmpty ? null : snap.docs.last,
      snap.docs.length == pageSize,
    );
  }

  Query<Map<String, dynamic>> _buildQuery(
      String search,
      int? intakeYear,
      PointsFilter filter,
      StudentSort sort,
      ) {
    final q = search.trim();

    // 1. Carian: no. matrik (ikut email) atau nama (huruf besar macam akaun Google)
    if (q.length >= 2) {
      if (RegExp(r'^[dD]\d').hasMatch(q)) {
        final v = q.toLowerCase();
        return _users
            .where('email', isGreaterThanOrEqualTo: v)
            .where('email', isLessThan: '$v')
            .orderBy('email');
      }
      final v = q.toUpperCase();
      return _users
          .where('name', isGreaterThanOrEqualTo: v)
          .where('name', isLessThan: '$v')
          .orderBy('name');
    }

    // 2. Tahun pengambilan: email bermula dengan d2023
    if (intakeYear != null) {
      final v = 'd$intakeYear';
      return _users
          .where('email', isGreaterThanOrEqualTo: v)
          .where('email', isLessThan: '$v')
          .orderBy('email');
    }

    // 3. Status points
    final target = ConfigService.instance.current.mychampTarget;
    switch (filter) {
      case PointsFilter.none:
        return _users.where('points', isEqualTo: 0);
      case PointsFilter.belowTarget:
        return _users.where('points', isLessThan: target).orderBy('points');
      case PointsFilter.reachedTarget:
        return _users
            .where('points', isGreaterThanOrEqualTo: target)
            .orderBy('points', descending: true);
      case PointsFilter.all:
        break;
    }

    // 4. Susunan biasa. Doc admin tiada medan points, jadi tak termasuk.
    return switch (sort) {
      StudentSort.pointsHigh => _users.orderBy('points', descending: true),
      StudentSort.pointsLow => _users.orderBy('points'),
      StudentSort.nameAZ => _users.orderBy('name'),
    };
  }
}