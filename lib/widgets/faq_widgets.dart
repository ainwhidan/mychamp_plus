import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/faq_content.dart';
import 'event_widgets.dart';
import 'settings_widgets.dart';

/// Tile kategori: bulatan hitam dengan ikon, label dan chevron.
class HelpCategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final int? badge;

  const HelpCategoryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge != null && badge! > 0) ...[
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.badgePrivate,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badge',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Senarai kategori FAQ dalam bentuk tile, diikuti tile tambahan (contohnya
/// Request Cancellation dan Contact Us).
class FaqCategoryList extends StatelessWidget {
  final List<FaqSection> sections;
  final bool admin;
  final List<Widget> extraTiles;

  const FaqCategoryList({
    super.key,
    required this.sections,
    required this.admin,
    this.extraTiles = const [],
  });

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (final s in sections)
        HelpCategoryTile(
          icon: s.icon,
          label: s.title,
          subtitle: '${s.items.length} questions',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FaqCategoryScreen(section: s, admin: admin),
            ),
          ),
        ),
      ...extraTiles,
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      itemCount: tiles.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        if (i == tiles.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Text(
              'Version $kAppVersion',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
            ),
          );
        }
        return tiles[i];
      },
    );
  }
}

/// Satu kategori: senarai soalan yang boleh dibuka untuk lihat jawapan.
class FaqCategoryScreen extends StatelessWidget {
  final FaqSection section;
  final bool admin;

  const FaqCategoryScreen({
    super.key,
    required this.section,
    required this.admin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: admin ? AppColors.adminBg : AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            admin
                ? AdminHeader(title: section.title)
                : StudentPageHeader(title: section.title),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                itemCount: section.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _FaqTile(item: section.items[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatefulWidget {
  final FaqItem item;
  const _FaqTile({required this.item});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 15, 14, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.item.question,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      LucideIcons.chevronDown,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox(width: double.infinity),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 10, right: 20),
                  child: Text(
                    widget.item.answer,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: const Color(0xFF3A3A3A),
                      height: 1.5,
                    ),
                  ),
                ),
                crossFadeState: _open
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contact Us: telefon, email dan laman web pejabat (hard coded dalam
/// faq_content.dart).
class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  /// Buka link. Kalau peranti tak dapat buka (contohnya simulator tiada app
  /// telefon atau email), salin teks ke clipboard.
  Future<void> _launch(
      BuildContext context,
      Uri uri, {
        required String fallbackText,
        required String what,
      }) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: fallbackText));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Could not open $what on this device. Copied: $fallbackText',
              ),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'Contact Us'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: AppColors.ink,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.headset,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          SupportContact.office,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          SupportContact.hours,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Contact us about payment verification, missing '
                              'points, refunds or anything the FAQ does not answer.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(fontSize: 12.5, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  HelpCategoryTile(
                    icon: LucideIcons.phone,
                    label: 'Call',
                    subtitle: SupportContact.phoneDisplay,
                    onTap: () => _launch(
                      context,
                      Uri(scheme: 'tel', path: SupportContact.phoneDial),
                      fallbackText: SupportContact.phoneDisplay,
                      what: 'the phone app',
                    ),
                  ),
                  const SizedBox(height: 12),
                  HelpCategoryTile(
                    icon: LucideIcons.mail,
                    label: 'Email',
                    subtitle: SupportContact.email,
                    onTap: () => _launch(
                      context,
                      Uri(
                        scheme: 'mailto',
                        path: SupportContact.email,
                        query: 'subject=${Uri.encodeComponent('MyChamp+ Enquiry')}',
                      ),
                      fallbackText: SupportContact.email,
                      what: 'an email app',
                    ),
                  ),
                  const SizedBox(height: 12),
                  HelpCategoryTile(
                    icon: LucideIcons.globe,
                    label: 'Website',
                    subtitle: 'Student Affairs Division (HEP)',
                    onTap: () => _launch(
                      context,
                      Uri.parse(SupportContact.website),
                      fallbackText: SupportContact.website,
                      what: 'the browser',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}