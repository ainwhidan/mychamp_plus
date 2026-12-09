import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/faq_content.dart';
import '../../widgets/faq_widgets.dart';
import '../../widgets/settings_widgets.dart';
import 'request_cancellation_screen.dart';

/// Student: FAQ & Help. Senarai kategori, Request Cancellation dan Contact Us.
class StudentHelpScreen extends StatelessWidget {
  const StudentHelpScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'FAQ & Help'),
            Expanded(
              child: FaqCategoryList(
                sections: studentFaq,
                admin: false,
                extraTiles: [
                  HelpCategoryTile(
                    icon: LucideIcons.calendarX,
                    label: 'Request Cancellation',
                    subtitle: 'Cancel a confirmed registration',
                    onTap: () =>
                        _open(context, const RequestCancellationScreen()),
                  ),
                  HelpCategoryTile(
                    icon: LucideIcons.phone,
                    label: 'Contact Us',
                    subtitle: 'Phone, email and website',
                    onTap: () => _open(context, const ContactUsScreen()),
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