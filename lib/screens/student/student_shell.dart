import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/semester.dart';
import '../../models/event_model.dart';
import '../../models/registration_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../services/reminder_service.dart';
import '../../services/semester_service.dart';
import '../../services/student_service.dart';
import '../role_select_screen.dart';
import 'browse_events_screen.dart';
import 'check_in_screen.dart';
import 'my_participations_screen.dart';
import 'my_profile_screen.dart';
import 'mychamp_points_screen.dart';
import 'payment_records_screen.dart';
import 'saved_events_screen.dart';
import 'student_home_screen.dart';
import 'student_settings_screen.dart';
import 'student_help_screen.dart';
import 'semester_reports_screen.dart';

/// Rangka utama student: 4 tab bawah dan drawer menu.
class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  /// Skrin lain boleh minta tukar tab, contohnya Check-In Success ke Home.
  static final tabRequest = ValueNotifier<int?>(null);

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell>
    with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Minta kebenaran notification dan jadualkan reminder event
    ReminderService.requestPermission();
    ReminderService.startStudentSync();
    StudentShell.tabRequest.addListener(_onTabRequest);
    WidgetsBinding.instance.addObserver(this);

    // Badge Check-In: event hari ini yang check-in sedang dibuka
    _regSub = StudentService.instance.watchMyRegistrations().listen((regs) {
      _todayRegs = regs.where(_needsCheckIn).toList();
      _refreshCheckInBadge();
    }, onError: (_) {});
    _badgeTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) => _refreshCheckInBadge(),
    );
  }

  StreamSubscription<List<RegistrationModel>>? _regSub;
  Timer? _badgeTimer;
  List<RegistrationModel> _todayRegs = const [];
  int _checkInBadge = 0;

  bool _needsCheckIn(RegistrationModel r) {
    final now = DateTime.now();
    final d = r.eventStartAt;
    return d.year == now.year &&
        d.month == now.month &&
        d.day == now.day &&
        r.status == RegistrationStatus.registered &&
        !r.isCheckedIn;
  }

  /// Baca masa check-in terkini setiap event hari ini (biasanya 0 hingga 2 event).
  Future<void> _refreshCheckInBadge() async {
    if (_todayRegs.isEmpty) {
      if (_checkInBadge != 0 && mounted) setState(() => _checkInBadge = 0);
      return;
    }
    final events = await Future.wait(
      _todayRegs.map((r) => EventService.instance.getOne(r.eventId)),
    );
    final now = DateTime.now();
    final open = events
        .whereType<EventModel>()
        .where((e) =>
    !now.isBefore(e.checkInOpenAt) && !now.isAfter(e.checkInCloseAt))
        .length;
    if (mounted && open != _checkInBadge) setState(() => _checkInBadge = open);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ReminderService.resync();
      _refreshCheckInBadge();
    }
  }

  void _onTabRequest() {
    final tab = StudentShell.tabRequest.value;
    if (tab == null || !mounted) return;
    StudentShell.tabRequest.value = null;
    _goTo(tab);
  }

  @override
  void dispose() {
    StudentShell.tabRequest.removeListener(_onTabRequest);
    WidgetsBinding.instance.removeObserver(this);
    _regSub?.cancel();
    _badgeTimer?.cancel();
    super.dispose();
  }

  void _goTo(int tab) => setState(() => _tab = tab);

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to use MyChamp+.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ReminderService.stopAndClear();
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
          (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      StudentHomeScreen(
        onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
        onLogout: _logout,
        onSeeAll: () => _goTo(1),
      ),
      BrowseEventsScreen(onBack: () => _goTo(0)),
      CheckInScreen(onBack: () => _goTo(0)),
      SavedEventsScreen(onBack: () => _goTo(0)),
    ];

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(0);
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.sky,
        drawer: _StudentDrawer(onLogout: _logout),
        body: IndexedStack(index: _tab, children: tabs),
        bottomNavigationBar: _StudentNavBar(
          current: _tab,
          onTap: _goTo,
          checkInBadge: _checkInBadge,
        ),
      ),
    );
  }
}

class _StudentNavBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  final int checkInBadge;

  const _StudentNavBar({
    required this.current,
    required this.onTap,
    this.checkInBadge = 0,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (LucideIcons.house, 'Home'),
      (LucideIcons.calendarDays, 'Events'),
      (LucideIcons.qrCode, 'Check-In'),
      (Icons.favorite, 'Saved'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sky,
        border: Border(top: BorderSide(color: Color(0xFF8E9BB8), width: 0.6)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              items[i].$1,
                              size: 24,
                              color: i == current
                                  ? AppColors.link
                                  : const Color(0xFF6B6B6B),
                            ),
                            if (i == 2 && checkInBadge > 0)
                              Positioned(
                                top: -4,
                                right: -8,
                                child: Container(
                                  constraints:
                                  const BoxConstraints(minWidth: 17),
                                  height: 17,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE05A5A),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    '$checkInBadge',
                                    style: GoogleFonts.inter(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$2,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight:
                            i == current ? FontWeight.w600 : FontWeight.w400,
                            color: i == current
                                ? AppColors.link
                                : const Color(0xFF6B6B6B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentDrawer extends StatelessWidget {
  final VoidCallback onLogout;
  const _StudentDrawer({required this.onLogout});


  void _open(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 18, 24, 6),
    child: Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 11,
        letterSpacing: 0.4,
        color: AppColors.muted,
      ),
    ),
  );

  Widget _item(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(LucideIcons.chevronRight, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 280,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
              child: Text(
                'MyChamp+',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            StreamBuilder<StudentProfile>(
              stream: StudentService.instance.watchProfile(),
              builder: (context, snap) {
                final p = snap.data;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _ProfilePhoto(url: p?.photoUrl),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p?.name ?? '...',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            // Semester ikut tahap student (D = Degree, E = Diploma)
                            StreamBuilder<List<SemesterRecord>>(
                              stream: SemesterService.instance.watchAll(),
                              builder: (context, semSnap) => Text(
                                p == null
                                    ? ''
                                    : SemesterTimeline(
                                  studyLevelOf(p.email),
                                  semSnap.data ?? const [],
                                ).current.label,
                                style: GoogleFonts.inter(fontSize: 10.5),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p?.matricNo ?? '',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            _section('MY ACCOUNT'),
            _item(
              LucideIcons.user,
              'My Profile',
                  () => _open(context, const MyProfileScreen()),
            ),
            _item(
              LucideIcons.star,
              'MyChamp Points',
                  () => _open(context, const MyChampPointsScreen()),
            ),
            _item(
              LucideIcons.clipboardList,
              'My Participations',
                  () => _open(context, const MyParticipationsScreen()),
            ),
            _item(
              LucideIcons.receipt,
              'Payment Records',
                  () => _open(context, const PaymentRecordsScreen()),
            ),
            _item(
              LucideIcons.fileText,
              'Semester Reports',
                  () => _open(context, const SemesterReportsScreen()),
            ),
            const Divider(indent: 12, endIndent: 12, height: 28),
            _section('SUPPORT & PREFERENCES'),
            _item(
              LucideIcons.lifeBuoy,
              'FAQ & Help',
                  () => _open(context, StudentHelpScreen()),
            ),
            _item(
              LucideIcons.settings,
              'Settings',
                  () => _open(context, StudentSettingsScreen()),
            ),
            const Spacer(),
            const Divider(indent: 12, endIndent: 12),
            InkWell(
              onTap: () {
                Navigator.pop(context);
                onLogout();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 6),
                child: Row(
                  children: [
                    const Icon(LucideIcons.logOut, size: 17, color: Colors.red),
                    const SizedBox(width: 10),
                    Text(
                      'Log Out',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Text(
                  'MyChamp+  |  Version 1.0',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar profil Google. Kalau tiada atau gagal dimuat, tunjuk ikon orang.
class _ProfilePhoto extends StatelessWidget {
  final String? url;
  const _ProfilePhoto({required this.url});

  @override
  Widget build(BuildContext context) {
    const size = 44.0;
    final fallback = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFD9D9D9),
        shape: BoxShape.circle,
      ),
      child: const Icon(LucideIcons.user, size: 20),
    );
    final link = url;
    if (link == null || link.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        link,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) =>
        progress == null ? child : fallback,
      ),
    );
  }
}