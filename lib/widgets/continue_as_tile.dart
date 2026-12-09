import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/last_account_store.dart';

/// Kad "Continue as" pada skrin login student. [scale] ikut skala skrin
/// login (lebar design 393), supaya saiz sama dengan elemen lain.
class ContinueAsTile extends StatelessWidget {
  final SavedAccount account;
  final double scale;
  final bool loading;
  final VoidCallback onContinue;
  final VoidCallback onRemove;

  /// Tinggi tambahan yang kad login perlukan bila tile ni dipaparkan.
  static const double extraHeight = 128;

  const ContinueAsTile({
    super.key,
    required this.account,
    required this.scale,
    required this.loading,
    required this.onContinue,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return Column(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10 * s),
          child: InkWell(
            borderRadius: BorderRadius.circular(10 * s),
            onTap: loading ? null : onContinue,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12 * s, 10 * s, 4 * s, 10 * s),
              child: Row(
                children: [
                  _avatar(s),
                  SizedBox(width: 10 * s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Continue as ${account.firstName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 13.5 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2 * s),
                        Text(
                          account.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11 * s,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (loading)
                    Padding(
                      padding: EdgeInsets.all(10 * s),
                      child: SizedBox(
                        width: 18 * s,
                        height: 18 * s,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.navy,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      onPressed: onRemove,
                      tooltip: 'Remove this account',
                      icon: Icon(
                        LucideIcons.x,
                        size: 16 * s,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 14 * s),
        Row(
          children: [
            const Expanded(child: Divider(color: Color(0xFFBDBDBD))),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10 * s),
              child: Text(
                'or',
                style: GoogleFonts.inter(
                  fontSize: 11.5 * s,
                  color: AppColors.muted,
                ),
              ),
            ),
            const Expanded(child: Divider(color: Color(0xFFBDBDBD))),
          ],
        ),
        SizedBox(height: 14 * s),
      ],
    );
  }

  Widget _avatar(double s) {
    final size = 40 * s;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
      ),
      child: Text(
        account.firstName.substring(0, 1).toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 16 * s,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
    final url = account.photoUrl;
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}