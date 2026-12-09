import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/faq_content.dart';
import '../widgets/event_widgets.dart';
import '../widgets/faq_widgets.dart';

/// Admin: Help & FAQ. Senarai kategori panduan untuk admin.
class AdminHelpScreen extends StatelessWidget {
  const AdminHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(title: 'Help & FAQ'),
            Expanded(
              child: FaqCategoryList(sections: adminFaq, admin: true),
            ),
          ],
        ),
      ),
    );
  }
}