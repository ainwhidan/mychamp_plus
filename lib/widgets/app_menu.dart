import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';

/// Satu pilihan dalam dropdown panel.
class AppMenuItem<T> {
  final T value;
  final IconData icon;
  final String label;

  /// Warna ikon dan teks. Contoh: merah untuk tindakan berisiko.
  final Color? color;

  const AppMenuItem({
    required this.value,
    required this.icon,
    required this.label,
    this.color,
  });
}

/// Dropdown panel standard MyChamp+: putih, lebar tetap, ikon di kiri dan
/// garisan antara setiap pilihan. Guna di semua screen supaya konsisten.
class AppMenuButton<T> extends StatelessWidget {
  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onSelected;

  /// Ikon butang pembuka. Diabaikan kalau [child] diberi.
  final IconData icon;

  /// Butang pembuka custom, contohnya pil status dalam Manage Payment.
  final Widget? child;

  static const double width = 220;
  static const double itemHeight = 52;

  const AppMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.icon = LucideIcons.circleEllipsis,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 6,
      shadowColor: Colors.black26,
      constraints: const BoxConstraints.tightFor(width: width),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      icon: child == null ? Icon(icon, size: 24) : null,
      itemBuilder: (_) => [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<T>(
            value: items[i].value,
            height: itemHeight,
            padding: EdgeInsets.zero,
            child: _row(items[i], isLast: i == items.length - 1),
          ),
      ],
      child: child,
    );
  }

  Widget _row(AppMenuItem<T> item, {required bool isLast}) {
    final color = item.color ?? AppColors.ink;
    return Container(
      height: itemHeight,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE3E3E3))),
      ),
      child: Row(
        children: [
          Icon(item.icon, size: 18, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              item.label,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}