import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/check_in_service.dart';
import '../services/event_service.dart';
import '../widgets/admin_event_widgets.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/brand.dart';
import '../widgets/app_menu.dart';

/// Admin: QR check-in untuk satu event. Simpan ke Photos atau papar full screen.
class EventQrScreen extends StatefulWidget {
  final EventModel event;
  const EventQrScreen({super.key, required this.event});

  @override
  State<EventQrScreen> createState() => _EventQrScreenState();
}

class _EventQrScreenState extends State<EventQrScreen> {
  final _posterKey = GlobalKey();
  late Future<String> _token =
  CheckInService.instance.getOrCreateToken(widget.event.id!);
  bool _saving = false;

  EventModel get _event => widget.event;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Status tetingkap check-in ikut masa sekarang.
  (String, Color) get _windowStatus {
    final now = DateTime.now();
    if (now.isBefore(_event.checkInOpenAt)) {
      return ('Check-in not open yet', const Color(0xFFB8862F));
    }
    if (now.isAfter(_event.checkInCloseAt)) {
      return ('Check-in closed', AppColors.badgeFull);
    }
    return ('Check-in open now', AppColors.badgeOpen);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final boundary = _posterKey.currentContext?.findRenderObject()
      as RenderRepaintBoundary?;
      if (boundary == null) throw const EventException('QR is not ready yet.');
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const EventException('Could not create image.');

      await Gal.putImageBytes(data.buffer.asUint8List());
      if (mounted) _toast('QR code saved to Photos.');
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    } on GalException {
      if (mounted) {
        _toast(
          'Could not save to Photos. Please allow photo access for '
              'MyChamp+ in Settings and try again.',
        );
      }
    } catch (_) {
      if (mounted) _toast('Could not save the QR code.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _regenerate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Generate a new QR?'),
        content: const Text(
          'The current QR code will stop working, including any copies you '
              'have saved or printed. Use this if the QR was shared by mistake.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _token = CheckInService.instance.regenerate(_event.id!);
    });
    try {
      await _token;
      if (mounted) _toast('New QR code generated.');
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  void _display(String token) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => QrDisplayScreen(event: _event, token: token),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = _windowStatus;
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: 'MyChamp Point',
          trailing: AppMenuButton<String>(
            icon: LucideIcons.ellipsis,
            onSelected: (_) => _regenerate(),
            items: const [
              AppMenuItem(
                value: 'regenerate',
                icon: LucideIcons.refreshCw,
                label: 'Generate New QR',
              ),
            ],
          ),
            ),
            Expanded(
              child: FutureBuilder<String>(
                future: _token,
                builder: (context, snap) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      EventTitleCard(event: _event),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: StatusBadge(
                          label: statusLabel,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _infoCard(),
                      const SizedBox(height: 16),
                      _qrSection(snap),
                      const SizedBox(height: 18),
                      if (snap.hasData) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: Column(
                            children: [
                              BlackPillButton(
                                label: 'Display QR',
                                onPressed: () => _display(snap.data!),
                              ),
                              const SizedBox(height: 10),
                              OutlinePillButton(
                                label: _saving
                                    ? 'Saving...'
                                    : 'Save to Photos',
                                onPressed: _saving ? null : _save,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Students who scan this QR during the check-in time '
                              'are marked present and receive the MyChamp points.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          EventInfoRow(
            icon: LucideIcons.scanLine,
            label: 'Check-In Time',
            value:
            '${Fmt.time(_event.checkInOpenAt)} - ${Fmt.time(_event.checkInCloseAt)}',
          ),
          EventInfoRow(
            icon: LucideIcons.award,
            label: 'MyChamp Points',
            value: '${_event.points} pts per student',
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _qrSection(AsyncSnapshot<String> snap) {
    if (snap.hasError) {
      final message = snap.error is EventException
          ? (snap.error as EventException).message
          : 'Could not load the QR code.';
      return Container(
        height: 280,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$message\nCheck your connection and Firestore rules.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
        ),
      );
    }
    if (!snap.hasData) {
      return Container(
        height: 360,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const CircularProgressIndicator(color: AppColors.navy),
      );
    }

    // RepaintBoundary: bahagian ni yang disimpan sebagai gambar
    return RepaintBoundary(
      key: _posterKey,
      child: QrPosterCard(event: _event, token: snap.data!, qrSize: 210),
    );
  }
}

/// Kad QR yang sama untuk skrin, gambar yang disimpan, dan paparan full screen.
class QrPosterCard extends StatelessWidget {
  final EventModel event;
  final String token;
  final double qrSize;

  const QrPosterCard({
    super.key,
    required this.event,
    required this.token,
    required this.qrSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const StarCluster(scale: 0.45),
              const SizedBox(width: 6),
              Text(
                'MyChamp+',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                Text(
                  event.title,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Fmt.dateShort(event.startAt)}  ·  ${event.venue}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: CheckInService.payload(event.id!, token),
            version: QrVersions.auto,
            size: qrSize,
            backgroundColor: Colors.white,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.navy,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Scan with MyChamp+ to check in',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '+${event.points} MyChamp points',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check-in: ${Fmt.time(event.checkInOpenAt)} - ${Fmt.time(event.checkInCloseAt)}',
            style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Paparan besar untuk ditunjuk di skrin projektor atau dipegang masa event.
class QrDisplayScreen extends StatelessWidget {
  final EventModel event;
  final String token;

  const QrDisplayScreen({super.key, required this.event, required this.token});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final qrSize = (size.width < size.height ? size.width : size.height) * 0.7;
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(LucideIcons.x, size: 26),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: QrPosterCard(
                    event: event,
                    token: token,
                    qrSize: qrSize,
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