import '../app/theme/adika_colors.dart';

enum PageId {
  login,
  otp,
  company,
  home,
  capture,
  history,
  assist,
  request,
  approvals,
  team,
  finance,
  slip,
  notifications,
  profile,
  complaint,
  report,
  receipt,
  tracking,
}

enum ActionId {
  checkIn,
  checkOut,
  sync,
  detail,
  assist,
  submit,
  approve,
  reject,
  correct,
  borrow,
  settle,
  download,
  read,
  password,
  close,
  upload,
}

enum Challenge { enroll, verify, authenticated }

enum Sensor { ready, denied, outside, inaccurate, offline }

typedef Company = ({String id, String name, String site, List<String> roles});
typedef Status = ({String label, Tone tone});
typedef Event = ({
  String id,
  DateTime day,
  String shift,
  String times,
  String status,
  String source,
  String? received,
  String version,
});
typedef Member = ({
  String id,
  String name,
  String site,
  int used,
  int? limit,
  bool today,
  String status,
  String time,
  String? reason,
});
typedef RequestType = ({String label, bool attachment});
typedef Approval = ({
  String id,
  String owner,
  String name,
  String role,
  String type,
  String dates,
  String reason,
  String status,
  Set<ActionId> actions,
});
typedef Slip = ({
  String period,
  String status,
  int net,
  Map<String, int> earnings,
  Map<String, int> deductions,
});
typedef Loan = ({
  int available,
  int ceiling,
  int reserved,
  bool overdue,
  String id,
  String stage,
  int paid,
  int total,
  int deduction,
  List<int> terms,
});
typedef Notice = ({
  String title,
  String summary,
  String ago,
  PageId target,
  bool read,
});
typedef Ticket = ({
  String number,
  String title,
  String category,
  String location,
  int step,
  List<String> timeline,
  DateTime date,
});
typedef ProofPolicy = ({int limit, int mb});

class ApiFailure implements Exception {
  const ApiFailure(this.code);
  final int code;
}

abstract interface class Gateway {
  Future<Challenge> login(String username, String password);
  Future<void> verify(String code, {required bool recovery});
  Future<List<Company>> memberships();
  Future<Workspace> open(String company);
  Future<void> logout();
  Future<PublicReport> publicForm(String qr);
}

abstract interface class Workspace {
  Company get company;
  String get name;
  String get nik;
  List<PageId> get menu;
  List<PageId> get tabs;
  Set<PageId> get access;
  Set<ActionId> get actions;
  Map<String, Status> get labels;
  DateTime get now;
  String get shift;
  Sensor get sensor;
  int get radius;
  int get distance;
  int get accuracy;
  int get maxAccuracy;
  int get queued;
  Future<void> capture();
  Future<void> sync();
  Future<List<Event>> history(DateTime month, int offset);
  List<DateTime> get months;
  List<Member> get members;
  Future<void> assist(String id, bool departure, String reason);
  List<RequestType> get types;
  int get balance;
  Future<int> workDays(DateTime start, DateTime end);
  Future<void> submit(
    RequestType type,
    DateTime start,
    DateTime end,
    String reason,
    bool attached,
  );
  List<Approval> get approvals;
  Future<void> decide(String id, bool approve, String reason);
  Future<List<Member>> team(String location, DateTime date);
  String get audit;
  int get linkMinutes;
  Future<void> proof(String id);
  Loan get loan;
  Future<void> borrow(int amount, int term);
  Future<void> settle();
  List<Slip> get slips;
  Future<void> download(String period);
  List<Notice> get notices;
  Future<void> markRead();
  Future<bool> canOpen(PageId page);
  Future<void> password(String current, String next);
  Ticket get ticket;
  List<String> get steps;
  ProofPolicy get policy;
  Future<void> closeTicket(int proofs);
}

abstract interface class PublicReport {
  String get location;
  List<String> get categories;
  ProofPolicy get policy;
  List<String> get steps;
  Future<({String number, String token})> send(
    String category,
    String description,
    String contact,
    int photos,
    bool captcha,
  );
  Future<Ticket> track(String token);
}
