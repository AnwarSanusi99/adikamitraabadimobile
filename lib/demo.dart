import 'app/theme/adika_colors.dart';
import 'core/gateway.dart';

// Synthetic fixtures only. No network, device permissions or credential storage.
const companies = [
  (
    id: 'CO-01',
    name: 'PT Adika Mitra Abadi',
    site: 'Gedung A',
    roles: ['Karyawan', 'Atasan'],
  ),
  (
    id: 'CO-02',
    name: 'PT Adika Karya Sentosa',
    site: 'Cabang Surabaya',
    roles: ['Karyawan'],
  ),
];
final demoTime = DateTime.utc(2026, 12, 28, 1, 14);
const stages = ['Baru', 'Diproses', 'Selesai'];
const limits = (limit: 3, mb: 5);
Future<void> pause() => Future<void>.delayed(const Duration(milliseconds: 320));

class DemoGateway implements Gateway {
  bool verified = false;
  String? account;
  final spaces = <(String, String), DemoWorkspace>{};
  @override
  Future<Challenge> login(String username, String password) async {
    await pause();
    verified = false;
    account = null;
    if (username == 'limit') throw const ApiFailure(429);
    if (username == 'gagal' || password.isEmpty) throw const ApiFailure(401);
    if (username == 'error') throw const ApiFailure(500);
    account = username;
    return username == 'baru' ? Challenge.enroll : Challenge.verify;
  }

  @override
  Future<void> verify(String code, {required bool recovery}) async {
    await pause();
    if (account == null || code != (recovery ? 'DEMO' : '123456')) {
      throw const ApiFailure(401);
    }
    verified = true;
  }

  @override
  Future<List<Company>> memberships() async {
    if (!verified) throw const ApiFailure(403);
    return account == 'tunggal' ? [companies.last] : companies;
  }

  @override
  Future<Workspace> open(String company) async {
    final allowed = await memberships();
    final pt = allowed.where((p) => p.id == company).firstOrNull;
    if (pt == null) throw const ApiFailure(403);
    final sensor =
        Sensor.values.where((s) => s.name == account).firstOrNull ??
        Sensor.ready;
    return spaces.putIfAbsent((
      account!,
      company,
    ), () => DemoWorkspace(pt, sensor, overdue: account == 'macet'));
  }

  @override
  Future<void> logout() async {
    verified = false;
    account = null;
  }

  @override
  Future<PublicReport> publicForm(String qr) async {
    await pause();
    if (qr != 'demo') throw const ApiFailure(403);
    return DemoReport();
  }
}

class DemoWorkspace implements Workspace {
  DemoWorkspace(this.company, this.sensor, {bool overdue = false}) {
    final full = company.id == companies.first.id;
    menu = [
      PageId.history,
      PageId.request,
      PageId.finance,
      PageId.slip,
      if (full) ...[
        PageId.assist,
        PageId.complaint,
        PageId.team,
        PageId.approvals,
      ],
    ];
    tabs = [
      PageId.home,
      PageId.history,
      full ? PageId.finance : PageId.request,
      PageId.profile,
    ];
    access = {...menu, ...tabs, PageId.notifications, PageId.capture};
    actions = {
      ActionId.checkIn,
      ActionId.detail,
      ActionId.sync,
      ActionId.submit,
      ActionId.upload,
      ActionId.borrow,
      ActionId.settle,
      ActionId.read,
      ActionId.password,
      if (full) ...[
        ActionId.assist,
        ActionId.approve,
        ActionId.reject,
        ActionId.correct,
        ActionId.close,
        ActionId.download,
      ],
    };
    if (!full) {
      members.clear();
      approvals.clear();
      events.clear();
      notices.removeLast();
    }
    loan = (
      available: full ? 2500000 : 1000000,
      ceiling: full ? 3500000 : 2000000,
      reserved: 0,
      overdue: overdue,
      id: 'KAS-002',
      stage: 'approved',
      paid: 1,
      total: 3,
      deduction: 500000,
      terms: [1, 2, 3],
    );
  }
  void require(ActionId a) {
    if (!actions.contains(a)) throw const ApiFailure(403);
  }

  @override
  final Company company;
  @override
  String get name => 'Budi Santoso';
  @override
  String get nik => 'DEMO-021';
  @override
  late final List<PageId> menu, tabs;
  @override
  late final Set<PageId> access;
  @override
  late final Set<ActionId> actions;
  @override
  final labels = {
    for (final (key, label, tone) in [
      ('online', 'Online • Tersinkron', Tone.success),
      ('offline', 'Offline', Tone.warning),
      ('waiting', 'Online • Ada antrean', Tone.info),
      ('queued', 'Antre Offline', Tone.warning),
      ('syncing', 'Menyinkronkan', Tone.info),
      ('accepted', 'Diterima', Tone.success),
      ('review', 'Perlu Tinjau', Tone.review),
      ('assisted', 'Bantuan Atasan', Tone.info),
      ('rejected', 'Ditolak', Tone.danger),
      ('present', 'Hadir', Tone.success),
      ('late', 'Telat', Tone.warning),
      ('absent', 'Belum', Tone.info),
      ('pending', 'Menunggu', Tone.warning),
      ('approved', 'Disetujui', Tone.success),
      ('final', 'Final', Tone.success),
      ('clear', 'Tanpa tunggakan', Tone.success),
      ('overdue', 'Menunggak', Tone.danger),
      ('settling', 'Menunggu konfirmasi keuangan', Tone.info),
    ])
      key: (label: label, tone: tone),
  };
  @override
  DateTime get now => demoTime;
  @override
  String get shift => 'Shift Pagi  •  08:00 – 17:00 WIB';
  @override
  final Sensor sensor;
  @override
  int get radius => 100;
  @override
  int get distance => sensor == Sensor.outside ? 160 : 24;
  @override
  int get accuracy => sensor == Sensor.inaccurate ? 80 : 12;
  @override
  int get maxAccuracy => 50;
  @override
  List<DateTime> get months => [now, DateTime.utc(2026, 11)];
  final events = <Event>[
    for (final (i, status) in [
      'queued',
      'accepted',
      'assisted',
      'review',
      'rejected',
      'syncing',
    ].indexed)
      (
        id: 'evt-$i',
        day: demoTime.subtract(Duration(days: i + 1)),
        shift: 'Shift Pagi',
        times: 'Masuk 08:14 • Pulang 17:00 WIB',
        status: status,
        source: status == 'assisted' ? 'Assisted' : 'Mandiri',
        received: ['queued', 'syncing'].contains(status) ? null : '08:15 WIB',
        version: 'v3',
      ),
  ];
  @override
  int get queued => events.where((e) => e.received == null).length;
  @override
  Future<void> capture() async {
    final first = actions.contains(ActionId.checkIn);
    final action = first ? ActionId.checkIn : ActionId.checkOut;
    require(action);
    if (sensor == Sensor.denied) throw const ApiFailure(403);
    await pause();
    require(action);
    actions.remove(action);
    if (first) actions.add(ActionId.checkOut);
    final offline = sensor == Sensor.offline;
    events.insert(0, (
      id: action.name,
      day: now,
      shift: shift,
      times: first ? 'Masuk 08:14 WIB' : 'Pulang 08:14 WIB',
      status: offline ? 'queued' : 'review',
      source: 'Mandiri',
      received: offline ? null : '08:14 WIB',
      version: 'v3',
    ));
  }

  @override
  Future<void> sync() async {
    require(ActionId.sync);
    await pause();
    if (sensor == Sensor.offline) throw const ApiFailure(503);
    for (final (i, e) in events.indexed) {
      if (e.received == null) {
        events[i] = (
          id: e.id,
          day: e.day,
          shift: e.shift,
          times: e.times,
          status: 'review',
          source: e.source,
          received: '28 Des 08:14 WIB',
          version: e.version,
        );
      }
    }
  }

  @override
  Future<List<Event>> history(DateTime month, int offset) async {
    await pause();
    return events
        .where((e) => e.day.month == month.month && e.day.year == month.year)
        .skip(offset)
        .take(4)
        .toList();
  }

  @override
  final members = <Member>[
    for (final (i, name) in [
      'Ayu Lestari',
      'Andi Wijaya',
      'Dewi Putri',
      'Rizki Saputra',
    ].indexed)
      (
        id: 'EMP-0$i',
        name: name,
        site: i == 3 ? 'Gedung B' : 'Gedung A',
        used: [1, 3, 3, 0][i],
        limit: i == 3 ? null : 3,
        today: i == 2,
        status: ['review', 'late', 'present', 'absent'][i],
        time: ['08:02 WIB', '08:24 WIB', '07:56 WIB', '—'][i],
        reason: i == 0 ? 'GPS kurang akurat' : null,
      ),
  ];
  final assisted = <(String, bool)>{};
  @override
  Future<void> assist(String id, bool departure, String reason) async {
    require(ActionId.assist);
    final i = members.indexWhere((e) => e.id == id);
    if (i < 0) throw const ApiFailure(403);
    final e = members[i];
    if (e.limit == null ||
        !e.today && e.used >= e.limit! ||
        reason.trim().isEmpty) {
      throw const ApiFailure(422);
    }
    if (!assisted.add((id, departure))) return;
    members[i] = (
      id: id,
      name: e.name,
      site: e.site,
      used: e.used + (e.today ? 0 : 1),
      limit: e.limit,
      today: true,
      status: 'present',
      time: departure ? e.time : '08:14 WIB',
      reason: e.reason,
    );
  }

  @override
  List<RequestType> get types => [
    for (final s in ['Cuti', 'Izin', 'Sakit', 'Lembur'])
      (label: s, attachment: s == 'Sakit'),
  ];
  @override
  int get balance => 8;
  @override
  Future<int> workDays(DateTime start, DateTime end) async {
    int count = 0;
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      if (d.weekday <= 5) count++;
    }
    return count;
  }

  @override
  final approvals = <Approval>[
    (
      id: 'REQ-01',
      owner: 'EMP-00',
      name: 'Ayu Lestari',
      role: 'Staf operasional',
      type: 'Cuti',
      dates: '29 – 30 Des 2026',
      reason: 'Keperluan keluarga',
      status: 'pending',
      actions: {ActionId.approve, ActionId.reject},
    ),
    (
      id: 'REQ-02',
      owner: 'EMP-01',
      name: 'Andi Wijaya',
      role: 'Teknisi',
      type: 'Lembur',
      dates: '28 Des 2026',
      reason: 'Pemeriksaan gedung',
      status: 'pending',
      actions: {ActionId.approve, ActionId.reject},
    ),
    (
      id: 'KAS-014',
      owner: 'EMP-02',
      name: 'Dewi Putri',
      role: 'Staf operasional',
      type: 'Kasbon',
      dates: '28 Des 2026',
      reason: 'Biaya pendidikan • 2 cicilan',
      status: 'pending',
      actions: {ActionId.approve, ActionId.reject},
    ),
  ];
  void addOwn(String type, String dates, String reason) {
    approvals.add((
      id: 'REQ-${approvals.length + 1}',
      owner: nik,
      name: name,
      role: company.roles.first,
      type: type,
      dates: dates,
      reason: reason,
      status: 'pending',
      actions: {ActionId.approve, ActionId.reject},
    ));
  }

  @override
  Future<void> submit(
    RequestType type,
    DateTime start,
    DateTime end,
    String reason,
    bool attached,
  ) async {
    require(ActionId.submit);
    if (!types.contains(type) ||
        type.attachment && !attached ||
        reason.isEmpty ||
        end.isBefore(start)) {
      throw const ApiFailure(422);
    }
    addOwn(
      type.label,
      '${start.day}/${start.month}/${start.year} – ${end.day}/${end.month}/${end.year}',
      reason,
    );
  }

  @override
  Future<void> decide(String id, bool approve, String reason) async {
    final action = approve ? ActionId.approve : ActionId.reject;
    require(action);
    final i = approvals.indexWhere((e) => e.id == id);
    if (i < 0) throw const ApiFailure(403);
    final e = approvals[i];
    if (e.owner == nik || !e.actions.contains(action)) {
      throw const ApiFailure(403);
    }
    if (!approve && reason.trim().isEmpty) throw const ApiFailure(422);
    approvals[i] = (
      id: id,
      owner: e.owner,
      name: e.name,
      role: e.role,
      type: e.type,
      dates: e.dates,
      reason: approve ? e.reason : '${e.reason} • Ditolak karena $reason',
      status: approve ? 'approved' : 'rejected',
      actions: <ActionId>{},
    );
  }

  @override
  Future<List<Member>> team(String location, DateTime date) async {
    if (!access.contains(PageId.team)) throw const ApiFailure(403);
    if (date.year != now.year ||
        date.month != now.month ||
        date.day != now.day) {
      return [];
    }
    return members
        .where((e) => location.isEmpty || e.site == location)
        .toList();
  }

  @override
  String get audit => '08:02 WIB • Masuk tercatat\n08:06 WIB • Koreksi diminta';
  @override
  int get linkMinutes => 5;
  @override
  Future<void> proof(String id) async {
    require(ActionId.correct);
    require(ActionId.detail);
    if (!members.any((m) => m.id == id)) throw const ApiFailure(403);
  }

  @override
  late Loan loan;
  void updateLoan(int amount, String stage) {
    final l = loan;
    loan = (
      available: l.available - amount,
      ceiling: l.ceiling,
      reserved: l.reserved + amount,
      overdue: l.overdue,
      id: l.id,
      stage: stage,
      paid: l.paid,
      total: l.total,
      deduction: l.deduction,
      terms: l.terms,
    );
  }

  @override
  Future<void> borrow(int amount, int term) async {
    require(ActionId.borrow);
    if (amount <= 0 ||
        amount > loan.available ||
        loan.overdue ||
        !loan.terms.contains(term)) {
      throw const ApiFailure(422);
    }
    updateLoan(amount, loan.stage);
    addOwn('Kasbon', '28 Des 2026', 'Cicilan $term bulan');
  }

  @override
  Future<void> settle() async {
    require(ActionId.settle);
    actions.remove(ActionId.settle);
    updateLoan(0, 'settling');
  }

  @override
  List<Slip> get slips => [
    for (final month in ['Desember', 'November'])
      (
        period: '$month 2026',
        status: 'final',
        net: 6850000,
        earnings: {
          'Gaji pokok': 6500000,
          'Transportasi': 750000,
          'Lembur': 320000,
        },
        deductions: {'BPJS': -220000, 'Kasbon': -500000},
      ),
  ];
  @override
  Future<void> download(String period) async {
    require(ActionId.download);
    if (!slips.any((s) => s.period == period)) throw const ApiFailure(403);
    await pause();
  }

  @override
  final notices = <Notice>[
    (
      title: 'Pengajuan cuti disetujui',
      summary: 'Lihat detail pengajuan',
      ago: '10 menit lalu',
      target: PageId.request,
      read: false,
    ),
    (
      title: 'Slip gaji tersedia',
      summary: 'Buka aplikasi untuk melihat',
      ago: '1 jam lalu',
      target: PageId.slip,
      read: false,
    ),
    (
      title: 'Komplain diproses',
      summary: 'Petugas meninjau laporan',
      ago: 'Kemarin',
      target: PageId.complaint,
      read: true,
    ),
  ];
  @override
  Future<void> markRead() async {
    require(ActionId.read);
    for (final (i, n) in notices.indexed) {
      notices[i] = (
        title: n.title,
        summary: n.summary,
        ago: n.ago,
        target: n.target,
        read: true,
      );
    }
  }

  @override
  Future<bool> canOpen(PageId page) async => access.contains(page);
  @override
  Future<void> password(String current, String next) async {
    require(ActionId.password);
    await pause();
  }

  @override
  List<String> get steps => stages;
  @override
  ProofPolicy get policy => limits;
  @override
  Ticket get ticket => (
    number: '#CMP-2026-0142',
    title: 'AC ruang lantai 2 tidak dingin',
    category: 'Fasilitas Gedung',
    location: company.site,
    step: actions.contains(ActionId.close) ? 1 : 2,
    timeline: [],
    date: now,
  );
  @override
  Future<void> closeTicket(int proofs) async {
    require(ActionId.close);
    require(ActionId.upload);
    if (proofs < 1 || proofs > policy.limit) throw const ApiFailure(422);
    actions.remove(ActionId.close);
  }
}

class DemoReport implements PublicReport {
  @override
  String get location => 'Gedung A • Lantai 2';
  @override
  List<String> get categories => ['Fasilitas Gedung', 'Kebersihan', 'Keamanan'];
  @override
  ProofPolicy get policy => limits;
  @override
  List<String> get steps => stages;
  Ticket? result;
  static const token = 'DEMO-X9AM-7Q2K';
  @override
  Future<({String number, String token})> send(
    String category,
    String description,
    String contact,
    int photos,
    bool captcha,
  ) async {
    if (!categories.contains(category) ||
        description.isEmpty ||
        photos < 0 ||
        photos > policy.limit ||
        !captcha) {
      throw const ApiFailure(422);
    }
    await pause();
    result = (
      number: '#CMP-2026-0145',
      title: description,
      category: category,
      location: location,
      step: 2,
      timeline: [
        '10:20 WIB • Laporan diterima',
        '10:35 WIB • Sedang ditangani',
        '14:20 WIB • Perbaikan selesai',
      ],
      date: demoTime,
    );
    return (number: result!.number, token: token);
  }

  @override
  Future<Ticket> track(String token) async {
    if (token != DemoReport.token || result == null) {
      throw const ApiFailure(403);
    }
    return result!;
  }
}
