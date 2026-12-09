import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/student_admin_service.dart';
import '../widgets/event_widgets.dart';
import 'student_details_screen.dart';
import '../services/config_service.dart';

/// Senarai student dengan carian, susunan, filter dan paging 25 rekod.
class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  State<ManageStudentsScreen> createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final _service = StudentAdminService.instance;
  final _search = TextEditingController();
  Timer? _debounce;

  String _query = '';
  StudentSort _sort = StudentSort.pointsHigh;
  PointsFilter _filter = PointsFilter.all;
  int? _intake;

  final List<StudentSummary> _items = [];
  dynamic _last;
  bool _hasMore = false;
  bool _loading = false;
  String? _error;

  /// Tahun pengambilan untuk filter: tahun semasa hingga 6 tahun ke belakang.
  late final List<int> _years = List.generate(7, (i) => DateTime.now().year - i);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _items.clear();
      _last = null;
      _hasMore = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _service.fetch(
        search: _query,
        intakeYear: _intake,
        filter: _filter,
        sort: _sort,
        after: _last,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _last = page.last;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load students.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _query = value;
      _reload();
    });
    setState(() {});
  }

  String get _sortLabel => switch (_sort) {
    StudentSort.pointsHigh => 'Highest points',
    StudentSort.pointsLow => 'Lowest points',
    StudentSort.nameAZ => 'Name A to Z',
  };

  Future<void> _pickSort() async {
    final picked = await _sheet<StudentSort>(
      'Sort by',
      [
        (StudentSort.pointsHigh, 'Highest points'),
        (StudentSort.pointsLow, 'Lowest points'),
        (StudentSort.nameAZ, 'Name A to Z'),
      ],
      _sort,
    );
    if (picked != null && picked != _sort) {
      _sort = picked;
      _reload();
    }
  }

  Future<void> _pickIntake() async {
    final picked = await _sheet<int>(
      'Intake year',
      [(0, 'All intakes'), for (final y in _years) (y, 'Intake $y')],
      _intake ?? 0,
    );
    if (picked != null) {
      _intake = picked == 0 ? null : picked;
      _reload();
    }
  }

  Future<T?> _sheet<T>(String title, List<(T, String)> options, T current) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => ConstrainedBox(
        // Paling tinggi 70% skrin. Kalau pilihan banyak, senarai boleh di scroll.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    for (final o in options)
                      ListTile(
                        title: Text(o.$2, style: GoogleFonts.inter(fontSize: 14)),
                        trailing: o.$1 == current
                            ? const Icon(LucideIcons.check, color: AppColors.navy)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, o.$1),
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

  @override
  Widget build(BuildContext context) {
    final target = ConfigService.instance.current.mychampTarget;
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Manage Students'),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: SizedBox(
                height: 40,
                child: TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search name or matric number',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                    prefixIcon: const Icon(
                      LucideIcons.search,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                      onPressed: () {
                        _search.clear();
                        _onSearch('');
                      },
                      icon: const Icon(LucideIcons.x, size: 16),
                    ),
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _dropdownChip(LucideIcons.arrowUpDown, _sortLabel, _pickSort,
                      enabled: _query.trim().length < 2 &&
                          _intake == null &&
                          _filter == PointsFilter.all),
                  const SizedBox(width: 8),
                  _dropdownChip(
                    LucideIcons.graduationCap,
                    _intake == null ? 'All intakes' : 'Intake $_intake',
                    _pickIntake,
                    selected: _intake != null,
                  ),
                  const SizedBox(width: 8),
                  for (final f in [
                    (PointsFilter.all, 'All'),
                    (PointsFilter.none, 'No points'),
                    (PointsFilter.belowTarget, 'Below $target pts'),
                    (PointsFilter.reachedTarget, 'Reached $target pts'),
                  ]) ...[
                    _filterChip(f.$2, _filter == f.$1, () {
                      if (_filter == f.$1) return;
                      _filter = f.$1;
                      _reload();
                    }),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(child: _list()),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    if (_error != null && _items.isEmpty) {
      return _message(LucideIcons.wifiOff, _error!);
    }
    if (_loading && _items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (_items.isEmpty) {
      return _message(LucideIcons.users, 'No students found.');
    }
    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        itemCount: _items.length + 1,
        itemBuilder: (_, i) {
          if (i == _items.length) return _footer();
          final s = _items[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _StudentTile(
              student: s,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentDetailsScreen(uid: s.uid),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _footer() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.navy),
        ),
      );
    }
    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: Text(
            'Showing ${_items.length} students',
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 60),
      child: OutlinedButton(
        onPressed: _loadMore,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.navy),
          shape: const StadiumBorder(),
        ),
        child: Text(
          'Load more',
          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _dropdownChip(
      IconData icon,
      String label,
      VoidCallback onTap, {
        bool selected = false,
        bool enabled = true,
      }) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF4A4A4A) : AppColors.card,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: selected ? Colors.white : AppColors.ink),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronDown,
                size: 14,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4A4A4A) : AppColors.card,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _StudentTile extends StatelessWidget {
  final StudentSummary student;
  final VoidCallback onTap;
  const _StudentTile({required this.student, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 14, 14, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${student.points}pts · ${student.eventsAttended} events',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                    Text(
                      student.matricNo,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}