import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/admin_badge_service.dart';
import '../services/admin_profile_service.dart';
import '../services/cancellation_service.dart';
import '../services/config_service.dart';
import '../services/notification_service.dart';
import '../widgets/bell_button.dart';
import '../widgets/settings_widgets.dart';
import 'admin_profile_screen.dart';
import 'admin_settings_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_search_sheet.dart';
import '../services/auth_service.dart';
import 'manage_hub_screen.dart';
import 'manage_participations_screen.dart';
import 'manage_payment_screen.dart';
import 'manage_students_screen.dart';
import 'role_select_screen.dart';
import '../widgets/admin_calendar.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _EventStats {
  final int today;
  final int total;
  const _EventStats(this.today, this.total);
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late Future<_EventStats> _stats;
  // Dua stream berasingan sebab dua StreamBuilder (nama dan avatar)
  final Stream<AdminProfile> _me = AdminProfileService.instance.watchMe();
  final Stream<AdminProfile> _meAvatar =
  AdminProfileService.instance.watchMe();


  final _badges = AdminBadgeService.instance;
  final Stream<int> _pendingPayments =
  AdminBadgeService.instance.pendingPayments();

  /// Badge Manage Participations: pendaftaran baru + permintaan cancel pending.
  Stream<int> _participationsBadge = Stream.value(0);

  /// Campur dua bilangan jadi satu badge.
  Stream<int> _withPendingRequests(Stream<int> newRegistrations) {
    var regs = 0;
    var requests = 0;
    StreamSubscription<int>? subA;
    StreamSubscription<int>? subB;
    late final StreamController<int> controller;
    controller = StreamController<int>(
      onListen: () {
        subA = newRegistrations.listen((v) {
          regs = v;
          controller.add(regs + requests);
        }, onError: (_) {});
        subB = CancellationService.instance.pendingCount().listen((v) {
          requests = v;
          controller.add(regs + requests);
        }, onError: (_) {});
      },
      onCancel: () async {
        await subA?.cancel();
        await subB?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<int> _newStudents = Stream.value(0);
  DateTime _inboxSeen = DateTime.now();

  /// Item bottom bar yang sedang aktif. 0 Dashboard, 1 Create, 2 Search, 3 More.
  int _navIndex = 0;

  /// Pop up butang kecil di atas More (Profile, Settings, Logout).
  bool _moreOpen = false;

  void _toggleMore() {
    setState(() {
      _moreOpen = !_moreOpen;
      _navIndex = _moreOpen ? 3 : 0;
    });
  }

  void _closeMore() {
    if (!_moreOpen) return;
    setState(() {
      _moreOpen = false;
      _navIndex = 0;
    });
  }

  /// Tonjolkan item semasa tindakan berjalan, kemudian kembali ke Dashboard.
  Future<void> _navAction(int index, Future<void> Function() action) async {
    setState(() => _navIndex = index);
    await action();
    if (mounted) setState(() => _navIndex = 0);
  }
  Stream<int> _inboxUnread = Stream.value(0);

  @override
  void initState() {
    super.initState();
    _stats = _loadStats();
    ConfigService.instance.startListening();
    _loadBadgeSince();
  }

  Future<void> _loadBadgeSince() async {
    final regSince = await _badges.lastSeen(AdminBadgeService.participations);
    final studentSince = await _badges.lastSeen(AdminBadgeService.students);
    final inboxSeen = await NotificationService.instance.adminLastSeen();
    if (!mounted) return;
    setState(() {
      _inboxSeen = inboxSeen;
      _inboxUnread = NotificationService.instance
          .watchAdminInbox(inboxSeen)
          .map((list) => list.where((n) => !n.read).length);
      _participationsBadge =
          _withPendingRequests(_badges.newRegistrationsSince(regSince));
      _newStudents = _badges.newStudentsSince(studentSince);
    });
  }

  /// Kosongkan badge "baru" bila admin buka skrin tu.
  void _clearBadge(String key) {
    _badges.markSeen(key);
    setState(() {
      if (key == AdminBadgeService.participations) {
        _participationsBadge = _withPendingRequests(
          _badges.newRegistrationsSince(DateTime.now()),
        );
      } else {
        _newStudents = _badges.newStudentsSince(DateTime.now());
      }
    });
  }

  Future<_EventStats> _loadStats() async {
    final events = _db.collection('events');
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final results = await Future.wait([
      events
          .where('startAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('startAt', isLessThan: Timestamp.fromDate(endOfDay))
          .count()
          .get(),
      events.count().get(),
    ]);

    return _EventStats(results[0].count ?? 0, results[1].count ?? 0);
  }

  Future<void> _refresh() async {
    final stats = _loadStats();
    setState(() => _stats = stats);
    try {
      await stats;
    } catch (_) {}
  }

  /// Buka screen lain, dan refresh nombor bila admin kembali ke dashboard.
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _refresh();
  }

  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminNotificationsScreen(lastSeen: _inboxSeen),
      ),
    );
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      _inboxSeen = now;
      _inboxUnread = NotificationService.instance
          .watchAdminInbox(now)
          .map((list) => list.where((n) => !n.read).length);
    });
  }

  Future<void> _logout() async {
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
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      extendBody: true,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: AppColors.navy,
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(23, 24, 23, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 28),
                    _buildOverview(),
                    const SizedBox(height: 14),
                    _buildQuickManagement(),
                    const SizedBox(height: 14),
                    const AdminCalendarSection(),
                  ],
                ),
              ),
            ),
          ),
          if (_moreOpen) ...[
            // Tekan mana mana tempat lain untuk tutup
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeMore,
              ),
            ),
            Positioned(
              right: 30,
              bottom: MediaQuery.paddingOf(context).bottom + 12 + 58 + 8,
              child: _MoreMenu(
                onProfile: () {
                  _closeMore();
                  _open(const AdminProfileScreen());
                },
                onSettings: () {
                  _closeMore();
                  _open(const AdminSettingsScreen());
                },
                onLogout: () {
                  _closeMore();
                  _logout();
                },
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _BottomNav(
        current: _navIndex,
        onDashboard: _closeMore,
        onCreate: () {
          _closeMore();
          _navAction(1, () => showCreateChoice(context));
        },
        onSearch: () {
          _closeMore();
          _navAction(2, () => showAdminSearch(context));
        },
        onMore: _toggleMore,
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<AdminProfile>(
                stream: _me,
                builder: (context, snap) => Text(
                  'Hi, ${snap.data?.displayName ?? 'Admin'}!',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: const Color(0xFF555555),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Admin Dashboard',
                style: GoogleFonts.inter(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        BellButton(unread: _inboxUnread, onTap: _openInbox),
        GestureDetector(
          onTap: () => _open(const AdminProfileScreen()),
          child: StreamBuilder<AdminProfile>(
            stream: _meAvatar,
            builder: (context, snap) => AdminAvatar(
              photoBase64: snap.data?.photoBase64,
              initial: snap.data?.initial ?? 'A',
              size: 56,
            ),
          ),
        ),
      ],
    );
  }

  Widget _blackCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildOverview() {
    return _blackCard(
      title: 'Event Overview',
      child: FutureBuilder<_EventStats>(
        future: _stats,
        builder: (context, snap) {
          String value(int Function(_EventStats s) pick) {
            if (snap.hasError) return '-';
            if (!snap.hasData) return '...';
            return '${pick(snap.data!)}';
          }

          return Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: value((s) => s.today),
                  label: "Today's Events",
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _StatTile(
                  value: value((s) => s.total),
                  label: 'Total Events',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQuickManagement() {
    final items = <(String, IconData, VoidCallback, Stream<int>)>[
      (
      'Manage Events &\nAnnouncements',
      LucideIcons.calendarDays,
          () => _open(const ManageHubScreen()),
      // Tiada badge untuk kad ni
      Stream.value(0),
      ),
      (
      'Manage\nParticipations',
      LucideIcons.clipboardList,
          () {
        _clearBadge(AdminBadgeService.participations);
        _open(const ManageParticipationsScreen());
      },
      _participationsBadge,
      ),
      (
      'Manage\nPayments',
      LucideIcons.wallet,
          () => _open(const ManagePaymentScreen()),
      _pendingPayments,
      ),
      (
      'Manage\nStudents',
      LucideIcons.graduationCap,
          () {
        _clearBadge(AdminBadgeService.students);
        _open(const ManageStudentsScreen());
      },
      _newStudents,
      ),
    ];

    return _blackCard(
      title: 'Quick Management',
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
        childAspectRatio: 1.23,
        children: [
          for (final item in items)
            StreamBuilder<int>(
              stream: item.$4,
              builder: (context, snap) => _ManageTile(
                label: item.$1,
                icon: item.$2,
                onTap: item.$3,
                badge: snap.data ?? 0,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  const _ManageTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: _tile()),
        if (badge > 0)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 22),
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE05A5A),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tile() {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 20, color: AppColors.ink),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.15,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int current;
  final VoidCallback onDashboard;
  final VoidCallback onCreate;
  final VoidCallback onSearch;
  final VoidCallback onMore;

  const _BottomNav({
    required this.current,
    required this.onDashboard,
    required this.onCreate,
    required this.onSearch,
    required this.onMore,
  });

  static const Color _pill = Color(0xFF4A4A4A);

  @override
  Widget build(BuildContext context) {
    final items = [
      (LucideIcons.layoutGrid, 'Dashboard', onDashboard),
      (LucideIcons.plus, 'Create', onCreate),
      (LucideIcons.search, 'Search', onSearch),
      (LucideIcons.menu, 'More', onMore),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        // Sama lebar dengan kotak Quick Management
        padding: const EdgeInsets.fromLTRB(23, 0, 23, 12),
        child: Container(
          height: 58,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(29),
          ),
          child: Row(
            // stretch: pill kelabu penuh tinggi bar
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  flex: i == current ? 5 : 3,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: items[i].$3,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: i == current ? _pill : Colors.transparent,
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            items[i].$1,
                            size: 22,
                            color: Colors.white,
                          ),
                          if (i == current) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                items[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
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

/// Butang kecil bertingkat di atas More, ikut design.
class _MoreMenu extends StatelessWidget {
  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onLogout;

  const _MoreMenu({
    required this.onProfile,
    required this.onSettings,
    required this.onLogout,
  });

  Widget _button(IconData icon, String label, VoidCallback onTap) {
    return Tooltip(
      message: label,
      child: Material(
        color: const Color(0xFF4A4A4A),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 52,
            height: 40,
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(LucideIcons.circleUser, 'Profile', onProfile),
        const SizedBox(height: 8),
        _button(LucideIcons.settings, 'Settings', onSettings),
        const SizedBox(height: 8),
        _button(LucideIcons.logOut, 'Logout', onLogout),
      ],
    );
  }
}