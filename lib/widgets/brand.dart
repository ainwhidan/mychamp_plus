import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';

/// "My" atas, "Champ+" bawah.
class BrandTitle extends StatelessWidget {
  final double fontSize;
  final double myRightPadding;

  const BrandTitle({
    super.key,
    required this.fontSize,
    this.myRightPadding = 0,
  });

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 0.95,
      color: AppColors.ink,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: EdgeInsets.only(right: myRightPadding),
          child: Text('My', style: style),
        ),
        Text('Champ+', style: style),
      ],
    );
  }
}

/// Tiga bintang biru dekat logo.
class StarCluster extends StatelessWidget {
  final double scale;
  const StarCluster({super.key, this.scale = 1});

  Widget _star(double size, double angle) => Transform.rotate(
    angle: angle,
    child: Icon(Icons.star, size: size * scale, color: AppColors.star),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62 * scale,
      height: 50 * scale,
      child: Stack(
        children: [
          Positioned(left: 14 * scale, top: 2 * scale, child: _star(34, -0.2)),
          Positioned(right: 0, top: 10 * scale, child: _star(26, 0.1)),
          Positioned(left: 0, bottom: 0, child: _star(26, 0.15)),
        ],
      ),
    );
  }
}