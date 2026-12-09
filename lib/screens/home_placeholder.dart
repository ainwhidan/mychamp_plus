import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'admin_dashboard_screen.dart';
import 'student/student_shell.dart';

/// Pintu masuk lepas login: admin ke dashboard, student ke StudentShell.
class HomePlaceholder extends StatelessWidget {
  final UserRole role;
  const HomePlaceholder({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    return role == UserRole.admin
        ? const AdminDashboardScreen()
        : const StudentShell();
  }
}
