import 'app_state.dart';
import 'db.dart';

/// Role-based access control. A person can hold several roles; the admin (Super Admin, who created the organisation) holds all of them.
/// The same matrix is enforced by the spreadsheet script (google-apps-script/Code.gs): a device never receives a record its roles
/// and assignments may not read, and the sheet refuses writes the roles may not make. Hiding screens is never the only control.
const roleLabels = <String, String>{
  'org_admin': 'Organisation Admin',
  'course_admin': 'Course Admin',
  'instructor': 'Instructor',
  'manager': 'Manager',
  'learner': 'Learner',
};

const roleHelp = <String, String>{
  'org_admin': 'Everything: courses, lessons, enrolments, certificates, users and reports.',
  'course_admin': 'Enrols learners, assigns instructors, issues certificates.',
  'instructor': 'Creates courses, lessons, assignments and quizzes; grades work.',
  'manager': 'Progress reports (read only).',
  'learner': 'Enrols, learns lessons in order, submits assignments, takes quizzes, sees own progress and certificate.',
};

/// Record types. `null` = every approved user.
const _read = <String, Set<String>?>{
  'unit': null,
  'course': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'lesson': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'enrolment': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'progress': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'assignment': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'submission': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'quiz': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'attempt': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'announcement': {'org_admin', 'course_admin', 'instructor', 'manager', 'learner'},
  'settings': null, 'audit': null,
};
const _write = <String, Set<String>?>{
  'unit': {'org_admin', 'course_admin'},
  'course': {'org_admin', 'course_admin', 'instructor'},
  'lesson': {'org_admin', 'course_admin', 'instructor'},
  'enrolment': {'org_admin', 'course_admin'},
  'progress': {'org_admin', 'course_admin', 'learner'},
  'assignment': {'org_admin', 'course_admin', 'instructor'},
  'submission': {'org_admin', 'course_admin', 'instructor', 'learner'},
  'quiz': {'org_admin', 'course_admin', 'instructor'},
  'attempt': {'org_admin', 'course_admin', 'instructor'},
  'announcement': {'org_admin', 'course_admin', 'instructor'},
  'settings': <String>{}, 'audit': null,
};

/// Types whose records belong to one branch / department (`unitId`); a person only sees the units they are assigned to.
const scopedTypes = <String>{'course', 'lesson', 'enrolment', 'progress', 'assignment', 'submission', 'quiz', 'attempt'};
/// Types a person may always read when they created the record themselves.
const ownReadTypes = <String>{'enrolment', 'progress', 'submission', 'attempt'};
/// For these types only the listed roles see every record; anyone else with access to the type sees only the records they created
/// or that are about them (`mobile` equals their number).
const readAllRoles = <String, Set<String>>{
  'enrolment': {'org_admin', 'course_admin', 'instructor', 'manager'},
  'progress': {'org_admin', 'course_admin', 'instructor', 'manager'},
  'submission': {'org_admin', 'course_admin', 'instructor', 'manager'},
  'attempt': {'org_admin', 'course_admin', 'instructor', 'manager'}
};
/// Roles that see every unit's records of a type.
const allUnitsFor = <String, Set<String>>{
  'course': {'course_admin', 'instructor', 'manager'},
  'lesson': {'course_admin', 'instructor', 'manager'},
  'enrolment': {'course_admin', 'instructor', 'manager'},
  'progress': {'course_admin', 'instructor', 'manager'},
  'assignment': {'course_admin', 'instructor', 'manager'},
  'submission': {'course_admin', 'instructor', 'manager'},
  'quiz': {'course_admin', 'instructor', 'manager'},
  'attempt': {'course_admin', 'instructor', 'manager'}
};

class Perms {
  static AppState get _a => AppState.instance;

  static bool _has(Set<String>? allowed) {
    if (_a.isAdmin) return true;
    if (allowed == null) return true;
    return _a.roles.any(allowed.contains);
  }

  static bool hasRole(String r) => _a.isAdmin || _a.roles.contains(r);
  static bool hasAny(Set<String> r) => _a.isAdmin || _a.roles.any(r.contains);
  static bool get seesAllUnits => _a.isAdmin || _a.roles.contains('org_admin') || _a.roles.contains('auditor');

  static bool canRead(String type) => _has(_read[type]) || ownReadTypes.contains(type);
  static bool canWrite(String type) => _has(_write[type]);

  /// Record-level rule (mirror of visible_() in Code.gs).
  static bool canSee(Rec r) {
    final t = r.type;
    if (_a.isAdmin) return true;
    if (ownReadTypes.contains(t) && r.by == _a.mobile) return true;
    if (!_has(_read[t])) return false;
    final all = readAllRoles[t];
    if (all != null && !_a.roles.any(all.contains)) {
      if (r.by != _a.mobile && r.s('mobile') != _a.mobile) return false;
    }
    if (scopedTypes.contains(t)) return _inScope(r);
    return true;
  }

  static bool _inScope(Rec r) {
    final m = r.s('unitId');
    if (m.isEmpty || seesAllUnits) return true;
    final all = allUnitsFor[r.type];
    if (all != null && _a.roles.any(all.contains)) return true;
    return _a.scope.contains(m);
  }

  static bool get manageUsers => _a.isAdmin;
  static bool get reports => _a.isAdmin || _a.roles.any(const {'org_admin', 'course_admin', 'instructor', 'manager'}.contains);

  static String rolesText(List<String> r) => r.isEmpty ? roleLabels['learner'] ?? '' : r.map((x) => roleLabels[x] ?? x).join(', ');
}
