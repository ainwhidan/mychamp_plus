import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../services/check_in_service.dart';
import '../../services/event_service.dart';
import '../../widgets/student_widgets.dart';
import 'check_in_success_screen.dart';

/// Scan QR check-in guna kamera, atau pilih gambar QR dari Photos.
class ScanQrScreen extends StatefulWidget {
  final EventModel event;
  const ScanQrScreen({super.key, required this.event});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _busy = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handle(String? raw) async {
    if (_busy || raw == null || raw.isEmpty) return;
    setState(() => _busy = true);
    await _controller.stop();
    try {
      final result = await CheckInService.instance.checkIn(
        rawQr: raw,
        expectedEventId: widget.event.id!,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CheckInSuccessScreen(
            event: widget.event,
            time: result.time,
            points: result.points,
          ),
        ),
      );
    } on EventException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
      setState(() => _busy = false);
      await _controller.start();
    }
  }

  Future<void> _pickFromPhotos() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final capture = await _controller.analyzeImage(file.path);
      final value = capture?.barcodes.firstOrNull?.rawValue;
      if (value == null) {
        if (mounted) showToast(context, 'No QR code found in that image.');
        return;
      }
      await _handle(value);
    } catch (_) {
      if (mounted) showToast(context, 'Could not read that image.');
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      setState(() => _torchOn = !_torchOn);
    } catch (_) {
      if (mounted) showToast(context, 'Flashlight is not available.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _busy ? null : () => Navigator.maybePop(context),
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  Text(
                    'Scan QR MyChamp',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Scan QR Code for MyChamp to record your attendance and earn '
                    'MyChamp points.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 11.5, height: 1.4),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Colors.black),
                      MobileScanner(
                        controller: _controller,
                        onDetect: (capture) =>
                            _handle(capture.barcodes.firstOrNull?.rawValue),
                      ),
                      // Bingkai bantu untuk letak QR di tengah
                      Center(
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white70, width: 2),
                          ),
                        ),
                      ),
                      if (_busy)
                        const ColoredBox(
                          color: Colors.black54,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      Positioned(
                        left: 14,
                        bottom: 14,
                        child: _roundButton(
                          _torchOn ? LucideIcons.flashlightOff : LucideIcons.flashlight,
                          _busy ? null : _toggleTorch,
                        ),
                      ),
                      Positioned(
                        right: 14,
                        bottom: 14,
                        child: _roundButton(
                          LucideIcons.image,
                          _busy ? null : _pickFromPhotos,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons.calendarCheck, size: 18),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Check-in closes at ${Fmt.time(e.checkInCloseAt)}',
                            style: GoogleFonts.inter(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${e.points} pts',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback? onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: AppColors.ink),
        ),
      ),
    );
  }
}