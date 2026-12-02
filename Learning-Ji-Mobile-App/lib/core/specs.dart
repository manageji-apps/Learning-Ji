import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tCourse = 'course';
const tLesson = 'lesson';
const tEnrolment = 'enrolment';
const tProgress = 'progress';
const tAssignment = 'assignment';
const tSubmission = 'submission';
const tQuiz = 'quiz';
const tAttempt = 'attempt';
const tAnnouncement = 'announcement';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tCourse, tLesson, tEnrolment, tProgress, tAssignment, tSubmission, tQuiz, tAttempt, tAnnouncement, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tCourse, tLesson, tEnrolment};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const courseStatuses = ['Draft', 'Published', 'Archived'];
const levels = ['Beginner', 'Intermediate', 'Advanced'];
const enrolStatuses = ['Enrolled', 'In progress', 'Completed', 'Dropped'];
const subStatuses = ['Submitted', 'Graded', 'Returned'];

final specUnit = Spec(
  type: tUnit, title: 'Academy', plural: 'Academies', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specCourse = Spec(
  type: tCourse, title: 'Course', plural: 'Courses', icon: Icons.school_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('title', 'Title', FT.text, req: true),
    Fld('category', 'Category', FT.text),
    Fld('description', 'Description', FT.multiline),
    Fld('durationHours', 'Duration (hours)', FT.number),
    Fld('instructor', 'Instructor', FT.text),
    Fld('level', 'Level', FT.choice, opts: levels, def: 'Beginner'),
    Fld('completeInDays', 'Complete within (days)', FT.number, def: '60'),
    Fld('status', 'Status', FT.choice, opts: courseStatuses, def: 'Draft'),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('category'), r.s('level'), r.s('instructor'), r.s('status')]),
  statusKey: 'status',
  alert: (r) => r.s('status') == 'Published' ? 1 : 0,
  children: [ChildDef(tLesson, 'courseId', 'Lessons'), ChildDef(tEnrolment, 'courseId', 'Learners'), ChildDef(tAssignment, 'courseId', 'Assignments'), ChildDef(tQuiz, 'courseId', 'Quizzes')],
);

final specLesson = Spec(
  type: tLesson, title: 'Lesson', plural: 'Lessons', icon: Icons.play_lesson_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('courseId', 'Course', FT.ref, ref: tCourse, req: true),
    Fld('module', 'Module', FT.text),
    Fld('title', 'Lesson', FT.text, req: true),
    Fld('order', 'Order', FT.number, req: true, def: '1'),
    Fld('content', 'Text', FT.multiline),
    Fld('link', 'Video / document link', FT.text),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('order'), r.s('title')], '. '),
  subtitleOf: (r) => _joinNonEmpty([r.s('courseName'), r.s('module')]),
  beforeSave: lessonBefore,
);

final specEnrolment = Spec(
  type: tEnrolment, title: 'Enrolment', plural: 'Enrolments and progress', icon: Icons.how_to_reg_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('courseId', 'Course', FT.ref, ref: tCourse, req: true),
    Fld('learner', 'Learner name', FT.text, req: true),
    Fld('mobile', 'Learner mobile (learner logs in with this)', FT.phone, req: true),
    Fld('startDate', 'Start date', FT.date),
    Fld('dueDate', 'Complete by', FT.date),
    Fld('doneCount', 'Lessons done', FT.number, hint: 'Worked out for you'),
    Fld('totalLessons', 'Total lessons', FT.number, hint: 'Worked out for you'),
    Fld('pct', 'Completion %', FT.number, hint: 'Worked out for you'),
    Fld('lastActivity', 'Last activity', FT.date),
    Fld('certNo', 'Certificate number', FT.text, hint: 'Given on completion'),
    Fld('status', 'Status', FT.choice, opts: enrolStatuses, def: 'Enrolled'),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('learner'), r.s('courseName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('pct').isEmpty ? '' : '${r.s('pct')}% done', r.s('certNo'), r.s('dueDate').isEmpty ? '' : 'by ' + fmtDate(r.s('dueDate')), r.s('status')]),
  statusKey: 'status',
  alert: (r) => enrolAlert(r),
  beforeSave: enrolBefore,
  children: [ChildDef(tProgress, 'enrolmentId', 'Lessons done'), ChildDef(tSubmission, 'enrolmentId', 'Submissions'), ChildDef(tAttempt, 'enrolmentId', 'Quiz attempts')],
);

final specProgress = Spec(
  type: tProgress, title: 'Lesson done', plural: 'Lessons done', icon: Icons.check_circle_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('enrolmentId', 'Enrolment', FT.ref, ref: tEnrolment, hint: 'Learners: choose your course'),
    Fld('lessonId', 'Lesson', FT.ref, ref: tLesson, req: true),
    Fld('doneOn', 'Done on', FT.date),
  ],
  titleOf: (r) => r.s('lessonName'),
  subtitleOf: (r) => _joinNonEmpty([r.s('enrolmentName'), fmtDate(r.s('doneOn'))]),
  dateKey: 'doneOn',
  descending: true,
  beforeSave: progressBefore,
  afterSave: progressAfter,
);

final specAssignment = Spec(
  type: tAssignment, title: 'Assignment', plural: 'Assignments', icon: Icons.assignment_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('courseId', 'Course', FT.ref, ref: tCourse, req: true),
    Fld('title', 'Title', FT.text, req: true),
    Fld('instructions', 'Instructions', FT.multiline),
    Fld('dueDate', 'Due date', FT.date),
    Fld('maxMarks', 'Maximum marks', FT.number, def: '10'),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('courseName'), r.s('dueDate').isEmpty ? '' : 'due ' + fmtDate(r.s('dueDate')), 'out of ${r.s('maxMarks')}']),
  dateKey: 'dueDate',
  alert: (r) => r.s('dueDate').isEmpty ? 0 : dateAlert(r.s('dueDate'), 3),
  beforeSave: courseUnitBefore,
  children: [ChildDef(tSubmission, 'assignmentId', 'Submissions')],
);

final specSubmission = Spec(
  type: tSubmission, title: 'Submission', plural: 'Submissions', icon: Icons.upload_file_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('assignmentId', 'Assignment', FT.ref, ref: tAssignment, req: true),
    Fld('enrolmentId', 'Enrolment', FT.ref, ref: tEnrolment, hint: 'Learners: choose your course'),
    Fld('answer', 'Answer / link', FT.multiline),
    Fld('submittedOn', 'Submitted on', FT.date),
    Fld('marks', 'Marks', FT.number),
    Fld('feedback', 'Feedback', FT.text),
    Fld('status', 'Status', FT.choice, opts: subStatuses, def: 'Submitted'),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('enrolmentName'), r.s('assignmentName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('submittedOn')), r.s('marks').isEmpty ? '' : '${r.s('marks')}/${r.s('maxMarks')}', r.s('status')]),
  statusKey: 'status',
  dateKey: 'submittedOn',
  descending: true,
  alert: (r) => r.s('status') == 'Submitted' ? 2 : 1,
  beforeSave: submissionBefore,
);

final specQuiz = Spec(
  type: tQuiz, title: 'Quiz', plural: 'Quizzes', icon: Icons.quiz_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('courseId', 'Course', FT.ref, ref: tCourse, req: true),
    Fld('title', 'Quiz', FT.text, req: true),
    Fld('maxMarks', 'Maximum marks', FT.number, req: true, def: '20'),
    Fld('passMarks', 'Pass marks', FT.number, req: true, def: '10'),
    Fld('attempts', 'Attempts allowed', FT.number, def: '3'),
    Fld('dueDate', 'Due date', FT.date),
    Fld('link', 'Quiz link (form / test)', FT.text),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('courseName'), 'pass ${r.s('passMarks')}/${r.s('maxMarks')}', '${r.s('attempts')} attempts']),
  dateKey: 'dueDate',
  alert: (r) => r.s('dueDate').isEmpty ? 0 : dateAlert(r.s('dueDate'), 3),
  beforeSave: courseUnitBefore,
  children: [ChildDef(tAttempt, 'quizId', 'Attempts')],
);

final specAttempt = Spec(
  type: tAttempt, title: 'Quiz result', plural: 'Quiz results', icon: Icons.emoji_events_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('quizId', 'Quiz', FT.ref, ref: tQuiz, req: true),
    Fld('enrolmentId', 'Enrolment', FT.ref, ref: tEnrolment, req: true),
    Fld('score', 'Score', FT.number, req: true),
    Fld('takenOn', 'Taken on', FT.date),
    Fld('passed', 'Result', FT.text, hint: 'Worked out for you'),
    Fld('attemptNo', 'Attempt', FT.number, hint: 'Worked out for you'),
    Fld('unitId', 'Academy', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('enrolmentName'), r.s('quizName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty(['${r.s('score')}/${r.s('maxMarks')}', r.s('passed'), 'attempt ${r.s('attemptNo')}']),
  dateKey: 'takenOn',
  descending: true,
  alert: (r) => r.s('passed') == 'Failed' ? 3 : 1,
  beforeSave: attemptBefore,
);

final specAnnouncement = Spec(
  type: tAnnouncement, title: 'Announcement', plural: 'Announcements', icon: Icons.campaign_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('title', 'Title', FT.text, req: true),
    Fld('courseId', 'Course (empty = everyone)', FT.ref, ref: tCourse),
    Fld('body', 'Message', FT.multiline),
    Fld('postedOn', 'Date', FT.date),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('courseName'), fmtDate(r.s('postedOn'))]),
  dateKey: 'postedOn',
  descending: true,
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tCourse: specCourse,
  tLesson: specLesson,
  tEnrolment: specEnrolment,
  tProgress: specProgress,
  tAssignment: specAssignment,
  tSubmission: specSubmission,
  tQuiz: specQuiz,
  tAttempt: specAttempt,
  tAnnouncement: specAnnouncement,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  if (spec.type == tCourse && f.key == 'status' && !Perms.hasAny({'org_admin', 'course_admin'})) return [for (final o in f.opts) if (o != 'Published') o];
  if (spec.type == tSubmission && f.key == 'status' && !Perms.hasAny({'org_admin', 'course_admin', 'instructor'})) return [for (final o in f.opts) if (o != 'Graded') o];
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}


// ====================================================================== learning rules
void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

Future<Rec?> _myEnrolment(String courseId) async {
  final me = normMobile(AppState.instance.mobile);
  for (final x in await Store.list(tEnrolment)) {
    if (normMobile(x.s('mobile')) == me && (courseId.isEmpty || x.s('courseId') == courseId)) return x;
  }
  return null;
}

/// Light red = not completed by the date, orange = within 7 days, green = on track / completed.
int enrolAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Completed') return 1;
  if (s == 'Dropped') return 0;
  if (r.s('dueDate').isEmpty) return 1;
  return dateAlert(r.s('dueDate'), 7);
}

Future<Map<String, dynamic>?> courseUnitBefore(Map<String, dynamic> data, Rec? existing) async {
  final c = await Store.get('${data['courseId'] ?? ''}');
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = c?.s('unitId') ?? '';
  return data;
}

Future<Map<String, dynamic>?> lessonBefore(Map<String, dynamic> data, Rec? existing) async {
  final c = await Store.get('${data['courseId'] ?? ''}');
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = c?.s('unitId') ?? '';
  final o = int.tryParse('${data['order'] ?? ''}') ?? 0;
  if (o < 1) {
    _say('Order must be 1 or more.');
    return null;
  }
  final dup = (await Store.list(tLesson)).where((x) => x.id != existing?.id && x.s('courseId') == '${data['courseId']}' && x.s('order') == '$o');
  if (dup.isNotEmpty) {
    _say('Lesson number $o is already used in this course.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> enrolBefore(Map<String, dynamic> data, Rec? existing) async {
  data['mobile'] = normMobile('${data['mobile'] ?? ''}');
  final c = await Store.get('${data['courseId'] ?? ''}');
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = c?.s('unitId') ?? '';
  if ('${data['startDate'] ?? ''}'.isEmpty) data['startDate'] = dateStr(today());
  if ('${data['dueDate'] ?? ''}'.isEmpty && c != null) {
    final days = int.tryParse(c.s('completeInDays')) ?? 0;
    if (days > 0) data['dueDate'] = dateStr(DateTime.parse('${data['startDate']}').add(Duration(days: days)));
  }
  if (existing == null) {
    if (c != null && c.s('status') != 'Published') {
      _say('${c.s('title')} is not published yet.');
      return null;
    }
    if ((await Store.list(tEnrolment)).any((x) => x.s('courseId') == '${data['courseId']}' && x.s('mobile') == '${data['mobile']}' && x.s('status') != 'Dropped')) {
      _say('This learner is already enrolled in this course.');
      return null;
    }
    data['totalLessons'] = (await Store.list(tLesson)).where((x) => x.s('courseId') == '${data['courseId']}').length;
    data['doneCount'] = 0;
    data['pct'] = 0;
  } else {
    for (final k in ['doneCount', 'totalLessons', 'pct', 'certNo', 'lastActivity']) {
      if (data[k] == null && existing.data[k] != null) data[k] = existing.data[k];
    }
  }
  return data;
}

/// A learner marks a lesson done; lessons must be done in order.
Future<Map<String, dynamic>?> progressBefore(Map<String, dynamic> data, Rec? existing) async {
  Rec? e = await Store.get('${data['enrolmentId'] ?? ''}');
  final l = await Store.get('${data['lessonId'] ?? ''}');
  if (e == null && l != null) e = await _myEnrolment(l.s('courseId'));
  if (e == null || l == null) {
    _say('Choose the lesson of a course you are enrolled in.');
    return null;
  }
  if (l.s('courseId') != e.s('courseId')) {
    _say('This lesson belongs to a different course.');
    return null;
  }
  final en = e;
  data['enrolmentId'] = en.id;
  data['mobile'] = en.s('mobile');
  data['courseId'] = en.s('courseId');
  if ('${data['doneOn'] ?? ''}'.isEmpty) data['doneOn'] = dateStr(today());
  final done = (await Store.list(tProgress)).where((x) => x.s('enrolmentId') == en.id && x.id != existing?.id).map((x) => x.s('lessonId')).toSet();
  if (done.contains(l.id)) {
    _say('This lesson is already marked done.');
    return null;
  }
  final order = int.tryParse(l.s('order')) ?? 1;
  final before = (await Store.list(tLesson)).where((x) => x.s('courseId') == l.s('courseId') && (int.tryParse(x.s('order')) ?? 0) < order);
  final missing = before.where((x) => !done.contains(x.id)).toList();
  if (missing.isNotEmpty) {
    missing.sort((a, b) => (int.tryParse(a.s('order')) ?? 0).compareTo(int.tryParse(b.s('order')) ?? 0));
    _say('Do lesson ${missing.first.s('order')} (${missing.first.s('title')}) first.');
    return null;
  }
  return data;
}

/// Updates the learner's completion; at 100% the course is completed and a certificate number is given.
Future<void> progressAfter(Rec r) async {
  final e = await Store.get(r.s('enrolmentId'));
  if (e == null) return;
  final total = (await Store.list(tLesson)).where((x) => x.s('courseId') == e.s('courseId')).length;
  final done = (await Store.list(tProgress)).where((x) => x.s('enrolmentId') == e.id).length;
  final pct = total == 0 ? 0 : (done * 100 / total).round();
  final complete = total > 0 && done >= total;
  var cert = e.s('certNo');
  if (complete && cert.isEmpty) {
    final n = (await Store.list(tEnrolment)).where((x) => x.s('certNo').isNotEmpty).length + 1;
    cert = 'LC-${today().year}-${n.toString().padLeft(4, '0')}';
  }
  final status = complete ? 'Completed' : (done > 0 ? 'In progress' : e.s('status'));
  if (e.s('doneCount') != '$done' || e.s('pct') != '$pct' || e.s('status') != status || e.s('certNo') != cert || e.s('totalLessons') != '$total') {
    await Store.save(tEnrolment, id: e.id, data: {...e.data, 'doneCount': done, 'totalLessons': total, 'pct': pct, 'status': status, 'certNo': cert, 'lastActivity': dateStr(today())}, audit: false);
  }
}

Future<Map<String, dynamic>?> submissionBefore(Map<String, dynamic> data, Rec? existing) async {
  final a = await Store.get('${data['assignmentId'] ?? ''}');
  Rec? e = await Store.get('${data['enrolmentId'] ?? ''}');
  if (e == null && a != null) e = await _myEnrolment(a.s('courseId'));
  if (e == null || a == null) {
    _say('Choose the assignment of a course you are enrolled in.');
    return null;
  }
  final en = e;
  data['enrolmentId'] = en.id;
  data['mobile'] = en.s('mobile');
  data['maxMarks'] = a.s('maxMarks');
  data['unitId'] = a.s('unitId');
  if ('${data['submittedOn'] ?? ''}'.isEmpty) data['submittedOn'] = dateStr(today());
  final m = double.tryParse('${data['marks'] ?? ''}');
  final max = double.tryParse(a.s('maxMarks')) ?? 0;
  if (m != null && (m < 0 || (max > 0 && m > max))) {
    _say('Marks must be between 0 and ${a.s('maxMarks')}.');
    return null;
  }
  if (m != null && '${data['status']}' == 'Submitted') data['status'] = 'Graded';
  if (existing == null && (await Store.list(tSubmission)).any((x) => x.s('assignmentId') == a.id && x.s('enrolmentId') == en.id)) {
    _say('This assignment is already submitted. Edit that submission.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> attemptBefore(Map<String, dynamic> data, Rec? existing) async {
  final q = await Store.get('${data['quizId'] ?? ''}');
  final e = await Store.get('${data['enrolmentId'] ?? ''}');
  if (q == null || e == null) {
    _say('Choose the quiz and the learner.');
    return null;
  }
  data['mobile'] = e.s('mobile');
  data['maxMarks'] = q.s('maxMarks');
  data['unitId'] = q.s('unitId');
  if ('${data['takenOn'] ?? ''}'.isEmpty) data['takenOn'] = dateStr(today());
  final score = double.tryParse('${data['score'] ?? ''}') ?? -1;
  final max = double.tryParse(q.s('maxMarks')) ?? 0;
  if (score < 0 || (max > 0 && score > max)) {
    _say('Score must be between 0 and ${q.s('maxMarks')}.');
    return null;
  }
  final mine = (await Store.list(tAttempt)).where((x) => x.s('quizId') == q.id && x.s('enrolmentId') == e.id && x.id != existing?.id).length;
  final allowed = int.tryParse(q.s('attempts')) ?? 0;
  if (existing == null && allowed > 0 && mine >= allowed) {
    _say('${e.s('learner')} has used all $allowed attempts.');
    return null;
  }
  data['attemptNo'] = existing == null ? mine + 1 : existing.s('attemptNo');
  data['passed'] = score >= (double.tryParse(q.s('passMarks')) ?? 0) ? 'Passed' : 'Failed';
  return data;
}
