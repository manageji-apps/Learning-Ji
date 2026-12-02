import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learning_ji/core/app_state.dart';
import 'package:learning_ji/core/db.dart';
import 'package:learning_ji/core/report_data.dart';
import 'package:learning_ji/core/store.dart';
import 'package:learning_ji/core/util.dart';
import 'package:learning_ji/screens/dashboard.dart';
import 'package:learning_ji/screens/forms.dart';
import 'package:learning_ji/screens/notifications_screen.dart';
import 'package:learning_ji/screens/reports_screen.dart';
import 'package:learning_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tCourse: {"title": "Intro to Accounting", "category": "Finance", "level": "Beginner", "instructor": "Ms Rao", "completeInDays": 60, "status": "Draft"},
    tLesson: {"courseName": "Intro to Accounting", "module": "Basics", "title": "What is a ledger", "order": 1, "link": "https://example.com/v1"},
    tEnrolment: {"learner": "Meera", "courseName": "Intro to Accounting", "mobile": "9333333331", "startDate": "2026-11-01", "dueDate": "2030-12-31", "doneCount": 1, "totalLessons": 2, "pct": 50, "status": "In progress"},
    tProgress: {"lessonName": "What is a ledger", "enrolmentName": "Meera - Intro to Accounting", "doneOn": "2026-11-02"},
    tAssignment: {"courseName": "Intro to Accounting", "title": "Journal entries", "dueDate": "2030-12-10", "maxMarks": 10},
    tSubmission: {"enrolmentName": "Meera - Intro to Accounting", "assignmentName": "Journal entries", "submittedOn": "2026-11-20", "maxMarks": 10, "status": "Submitted"},
    tQuiz: {"courseName": "Intro to Accounting", "title": "Basics quiz", "maxMarks": 20, "passMarks": 10, "attempts": 3},
    tAttempt: {"enrolmentName": "Meera - Intro to Accounting", "quizName": "Basics quiz", "score": 15, "maxMarks": 20, "passed": "Passed", "attemptNo": 1},
    tAnnouncement: {"title": "Live doubt session on Friday", "courseName": "Intro to Accounting", "postedOn": "2026-11-25"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });

  test('learning: lessons in order, completion, certificate and quiz attempts', () async {
    final c = await Store.save(tCourse, data: {'title': 'Test course', 'status': 'Published', 'completeInDays': 30});
    final l1 = await Store.save(tLesson, data: {'courseId': c.id, 'title': 'One', 'order': 1});
    final l2 = await Store.save(tLesson, data: {'courseId': c.id, 'title': 'Two', 'order': 2});
    expect(await lessonBefore({'courseId': c.id, 'title': 'Dup', 'order': 2}, null), isNull);
    final e0 = await enrolBefore({'courseId': c.id, 'learner': 'Kavi', 'mobile': '9333333381'}, null);
    expect(e0!['totalLessons'], 2);
    expect('${e0['dueDate']}', isNotEmpty);
    final e = await Store.save(tEnrolment, data: e0);
    expect(await enrolBefore({'courseId': c.id, 'learner': 'Kavi', 'mobile': '9333333381'}, null), isNull);
    expect(await progressBefore({'enrolmentId': e.id, 'lessonId': l2.id}, null), isNull);
    final p1 = await progressBefore({'enrolmentId': e.id, 'lessonId': l1.id}, null);
    await Store.save(tProgress, data: p1!);
    expect((await Store.get(e.id))!.s('pct'), '50');
    final p2 = await progressBefore({'enrolmentId': e.id, 'lessonId': l2.id}, null);
    await Store.save(tProgress, data: p2!);
    final done = (await Store.get(e.id))!;
    expect(done.s('status'), 'Completed');
    expect(done.s('certNo'), isNotEmpty);
    final q = await Store.save(tQuiz, data: {'courseId': c.id, 'title': 'Q', 'maxMarks': 20, 'passMarks': 10, 'attempts': 1});
    final a1 = await attemptBefore({'quizId': q.id, 'enrolmentId': e.id, 'score': 5}, null);
    expect(a1!['passed'], 'Failed');
    await Store.save(tAttempt, data: a1);
    expect(await attemptBefore({'quizId': q.id, 'enrolmentId': e.id, 'score': 15}, null), isNull);
  });
}
