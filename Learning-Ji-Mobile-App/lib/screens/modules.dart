import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';


/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.school_rounded, 'Courses', const Color(0xFF2F6AE0), () => Perms.canRead(tCourse), () => EntityListScreen(spec: specCourse, prefill: {'status': 'Draft'})),
      Module(Icons.play_lesson_rounded, 'Lessons', const Color(0xFF8B6CF0), () => Perms.canRead(tLesson), () => EntityListScreen(spec: specLesson)),
      Module(Icons.how_to_reg_rounded, 'Enrolments and progress', const Color(0xFF2EA66B), () => Perms.canRead(tEnrolment), () => EntityListScreen(spec: specEnrolment, prefill: {'startDate': dateStr(today()), 'status': 'Enrolled'})),
      Module(Icons.check_circle_rounded, 'Lessons done', const Color(0xFF2EA66B), () => Perms.canRead(tProgress), () => EntityListScreen(spec: specProgress, prefill: {'doneOn': dateStr(today())})),
      Module(Icons.assignment_rounded, 'Assignments', const Color(0xFFF08A24), () => Perms.canRead(tAssignment), () => EntityListScreen(spec: specAssignment)),
      Module(Icons.upload_file_rounded, 'Submissions', const Color(0xFFF0668F), () => Perms.canRead(tSubmission), () => EntityListScreen(spec: specSubmission, prefill: {'submittedOn': dateStr(today()), 'status': 'Submitted'})),
      Module(Icons.quiz_rounded, 'Quizzes', const Color(0xFF2F6AE0), () => Perms.canRead(tQuiz), () => EntityListScreen(spec: specQuiz)),
      Module(Icons.emoji_events_rounded, 'Quiz results', const Color(0xFF8B6CF0), () => Perms.canRead(tAttempt), () => EntityListScreen(spec: specAttempt, prefill: {'takenOn': dateStr(today())})),
      Module(Icons.campaign_rounded, 'Announcements', const Color(0xFFF0668F), () => Perms.canRead(tAnnouncement), () => EntityListScreen(spec: specAnnouncement, prefill: {'postedOn': dateStr(today())})),

      Module(Icons.apartment_rounded, 'Academies', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tCourse)) (Icons.school_rounded, 'Create a course', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specCourse, prefill: {'status': 'Draft'})),
      if (Perms.canWrite(tEnrolment)) (Icons.how_to_reg_rounded, 'Enrol a learner', const Color(0xFF2EA66B), () => EntityEditScreen(spec: specEnrolment, prefill: {'startDate': dateStr(today()), 'status': 'Enrolled'})),
      if (Perms.canWrite(tLesson)) (Icons.play_lesson_rounded, 'Add a lesson', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specLesson)),
      if (Perms.canWrite(tProgress)) (Icons.check_circle_rounded, 'Mark a lesson done', const Color(0xFF2EA66B), () => EntityEditScreen(spec: specProgress, prefill: {'doneOn': dateStr(today())})),
      if (Perms.canWrite(tSubmission)) (Icons.upload_file_rounded, 'Submit / grade work', const Color(0xFFF0668F), () => EntityEditScreen(spec: specSubmission, prefill: {'submittedOn': dateStr(today()), 'status': 'Submitted'})),
      if (Perms.canWrite(tQuiz)) (Icons.quiz_rounded, 'Create a quiz', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specQuiz)),

    ];
