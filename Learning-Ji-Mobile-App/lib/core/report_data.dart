import 'db.dart';
import 'store.dart';
import 'util.dart';

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> notes;
  ReportTable(this.title, this.headers, this.rows, {this.notes = const []});
}

class DateRange {
  final DateTime from, to; // inclusive
  const DateRange(this.from, this.to);
  bool has(String? s) {
    final d = parseDate(s);
    return d != null && !d.isBefore(from) && !d.isAfter(to);
  }

  String get label => '${fmtDate(dateStr(from))} to ${fmtDate(dateStr(to))}';
}

String _n(num v) => v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(1);
String d(Rec x, String k) => x.s(k).isEmpty ? '' : fmtDate(x.s(k));

/// The reports of the requirements document. Every figure is calculated from the recorded data, not typed in.
const reportNames = ['Course completion', 'Learner progress', 'Quiz results', 'Assignment submissions', 'Inactive learners', 'Certificates issued'];

Future<ReportTable> buildReport(String name, DateRange r) async {
  switch (name) {
    case 'Course completion':
      final es = await Store.list(tEnrolment);
      final by = <String, List<Rec>>{};
      for (final e in es) {
        by.putIfAbsent(e.s('courseName'), () => []).add(e);
      }
      final rows = [for (final e in by.entries) [e.key, '${e.value.length}', '${e.value.where((x) => x.s('status') == 'Completed').length}', '${(e.value.where((x) => x.s('status') == 'Completed').length * 100 / e.value.length).toStringAsFixed(0)}%']];
      rows.sort((a, b) => a[0].compareTo(b[0]));
      return ReportTable(name, ['Course', 'Enrolled', 'Completed', 'Completion'], rows, notes: [r.label]);
    case 'Learner progress':
      final rows = [for (final x in await Store.sorted(tEnrolment)) if (r.has(x.s('startDate')) && (x.s('status') != 'Dropped')) [x.s('learner'), x.s('courseName'), d(x, 'startDate'), x.s('doneCount'), x.s('totalLessons'), x.s('pct'), d(x, 'dueDate'), x.s('status')]];
      return ReportTable(name, ['Learner', 'Course', 'Started', 'Done', 'Of', '%', 'Complete by', 'Status'], rows, notes: []);
    case 'Quiz results':
      final rows = [for (final x in await Store.sorted(tAttempt)) if (r.has(x.s('takenOn'))) [x.s('quizName'), x.s('enrolmentName'), x.s('attemptNo'), x.s('score'), x.s('maxMarks'), x.s('passed')]];
      return ReportTable(name, ['Quiz', 'Learner', 'Attempt', 'Score', 'Out of', 'Result'], rows, notes: []);
    case 'Assignment submissions':
      final rows = [for (final x in await Store.sorted(tSubmission)) if (r.has(x.s('submittedOn'))) [x.s('assignmentName'), x.s('enrolmentName'), d(x, 'submittedOn'), x.s('marks'), x.s('status')]];
      return ReportTable(name, ['Assignment', 'Learner', 'Submitted', 'Marks', 'Status'], rows, notes: []);
    case 'Inactive learners':
      final rows = [for (final x in await Store.sorted(tEnrolment)) if (((x.s('status') == 'Enrolled' || x.s('status') == 'In progress') && (x.s('lastActivity').isEmpty || daysTo(x.s('lastActivity')) < -14))) [x.s('learner'), x.s('courseName'), x.s('mobile'), d(x, 'lastActivity'), x.s('pct')]];
      return ReportTable(name, ['Learner', 'Course', 'Mobile', 'Last activity', '%'], rows, notes: ['No lesson done for more than 14 days.']);
    case 'Certificates issued':
      final rows = [for (final x in await Store.sorted(tEnrolment)) if ((x.s('certNo').isNotEmpty)) [x.s('certNo'), x.s('learner'), x.s('courseName'), d(x, 'lastActivity')]];
      return ReportTable(name, ['Certificate', 'Learner', 'Course', 'Completed'], rows, notes: []);
  }
  return ReportTable(name, ['Report'], const [], notes: ['Unknown report']);
}
