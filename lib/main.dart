import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app/theme/adika_colors.dart';
import 'app/theme/adika_theme.dart';
import 'core/widgets/catalog.dart';
import 'core/gateway.dart';
import 'demo.dart';

part 'features/auth.dart';
part 'features/attendance.dart';
part 'features/operations.dart';
part 'features/finance.dart';
part 'features/account.dart';
part 'features/reports.dart';

// Kasbon masih dipertahankan di domain dan API, tetapi sementara tidak
// ditampilkan di aplikasi mobile.
const hiddenMobilePages = {PageId.finance};

void main() => runApp(Adika(DemoGateway(), qr: Uri.base.queryParameters['qr']));

class Adika extends StatelessWidget {
  const Adika(this.api, {super.key, this.qr, this.mode = ThemeMode.light});
  final Gateway api;
  final String? qr;
  final ThemeMode mode;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Adika',
    theme: adikaTheme(false),
    darkTheme: adikaTheme(true),
    themeMode: mode,
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Screen(api, qr == null ? PageId.login : PageId.report, qr: qr),
  );
}

class Screen extends StatefulWidget {
  const Screen(
    this.api,
    this.page, {
    super.key,
    this.space,
    this.qr,
    this.challenge = Challenge.verify,
    this.companies = const [],
    this.report,
    this.receipt,
    this.ticket,
  });
  final Gateway api;
  final PageId page;
  final Workspace? space;
  final String? qr;
  final Challenge challenge;
  final List<Company> companies;
  final PublicReport? report;
  final ({String number, String token})? receipt;
  final Ticket? ticket;
  @override
  State<Screen> createState() => _ScreenState();
}

class _ScreenState extends State<Screen> {
  void redraw(VoidCallback change) => setState(change);
  Workspace get data => widget.space!;
  Gateway get api => widget.api;
  PageId get page => widget.page;
  bool allows(ActionId action) => data.actions.contains(action);
  bool isVisible(PageId id) => !hiddenMobilePages.contains(id);
  bool has(PageId id) => isVisible(id) && data.access.contains(id);
  ViewState state = ViewState.ready;
  String? error;
  final fields = <String, TextEditingController>{};
  TextEditingController field(String name) =>
      fields.putIfAbsent(name, TextEditingController.new);
  String value(String key) => field(key).text.trim();
  bool hide = true,
      recovery = false,
      departure = false,
      past = false,
      attached = false,
      captcha = false;
  int selected = 0, photos = 0, workdays = 0;
  String? choice, location;
  DateTimeRange? range;
  DateTime? date;
  List<Event> events = [];
  List<Member> members = [];
  PublicReport? report;
  Future<void> Function()? retryLoad;
  @override
  void initState() {
    super.initState();
    report = widget.report;
    if (!isVisible(page) || (widget.space != null && !has(page))) {
      state = ViewState.forbidden;
      return;
    }
    if (page == PageId.history ||
        page == PageId.team ||
        page == PageId.report) {
      state = ViewState.loading;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          reload();
        }
      });
    }
  }

  void reload() => run(() async {
    if (page == PageId.history) {
      events = await data.history(date ?? data.now, 0);
    }
    if (page == PageId.team) {
      members = await data.team(location ?? '', date ?? data.now);
    }
    if (page == PageId.report) {
      report = await api.publicForm(widget.qr ?? '');
    }
  }, loading: true);
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void fail(String message) => setState(() => error = message);
  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> run(
    Future<void> Function() operation, {
    bool loading = false,
  }) async {
    if (!mounted || state == ViewState.pending) return;
    setState(() {
      state = loading ? ViewState.loading : ViewState.pending;
      error = null;
    });
    try {
      await operation();
    } catch (e) {
      if (!mounted) return;
      final code = e is ApiFailure ? e.code : 0;
      if (code == 403) {
        state = ViewState.forbidden;
      } else if (code == 401 || code == 429 || code == 422) {
        error = switch (code) {
          401 => 'Data masuk atau kode tidak valid.',
          429 => 'Terlalu banyak percobaan. Coba lagi nanti.',
          _ => 'Data tidak valid. Periksa kembali isian.',
        };
      } else {
        state = ViewState.error;
        retryLoad = loading ? operation : null;
      }
    } finally {
      if (mounted) {
        setState(() {
          if (state == ViewState.pending || state == ViewState.loading) {
            state = ViewState.ready;
          }
        });
      }
    }
  }

  void open(
    PageId id, {
    Workspace? space,
    bool reset = false,
    bool replace = false,
    Challenge? challenge,
    List<Company>? companies,
    PublicReport? form,
    ({String number, String token})? receipt,
    Ticket? ticket,
    String? qr,
  }) {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    if (!isVisible(id)) return;
    final target = Screen(
      api,
      id,
      space: id == PageId.login ? null : space ?? widget.space,
      companies: id == PageId.login ? const [] : companies ?? widget.companies,
      challenge: challenge ?? Challenge.verify,
      report: form ?? report,
      receipt: receipt ?? widget.receipt,
      ticket: ticket,
      qr: qr,
    );
    final route = MaterialPageRoute<void>(builder: (_) => target);
    final navigator = Navigator.of(context);
    if (reset) {
      navigator.pushAndRemoveUntil(route, (_) => false);
    } else if (replace) {
      navigator.pushReplacement(route);
    } else {
      navigator.push(route).then((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  Widget input(
    String label, {
    bool secret = false,
    Widget? suffix,
    IconData? icon,
    int lines = 1,
    bool digits = false,
    Iterable<String>? hints,
    ValueChanged<String>? changed,
  }) => TextField(
    controller: field(label),
    obscureText: secret,
    autofillHints: hints,
    autocorrect: false,
    onChanged: changed,
    keyboardType: digits ? TextInputType.number : null,
    inputFormatters: digits ? [FilteringTextInputFormatter.digitsOnly] : null,
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: suffix,
      prefixIcon: icon == null ? null : Icon(icon),
    ),
  );
  Widget button(String label, VoidCallback? tap, {IconData? icon}) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: tap,
      icon: icon == null ? null : Icon(icon),
      label: Text(label, textAlign: TextAlign.center),
    ),
  );
  Widget title(String label) => Text(label, style: context.type.titleMedium);
  Widget note(String label) => Text(label, style: context.type.bodySmall);
  Widget badge(String code) {
    final status = data.labels[code];
    return StatusBadge(
      status?.label ?? 'Status belum tersedia',
      status?.tone ?? Tone.info,
    );
  }

  Widget dropdown(
    String label,
    List<String> values,
    String? current,
    ValueChanged<String> change,
  ) => DropdownButtonFormField<String>(
    key: ValueKey((label, current)),
    initialValue: current,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final v in values)
        DropdownMenuItem(
          value: v,
          child: Text(v, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) {
      if (v != null) change(v);
    },
  );
  Widget segments(List<String> labels, int active, ValueChanged<int> change) =>
      SegmentedButton<int>(
        showSelectedIcon: false,
        segments: [
          for (final (i, label) in labels.indexed)
            ButtonSegment(
              value: i,
              label: Text(label, textAlign: TextAlign.center),
            ),
        ],
        selected: {active},
        onSelectionChanged: (s) => change(s.first),
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? context.colors.primary
                : context.colors.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? context.colors.onPrimary
                : context.colors.onSurface,
          ),
        ),
      );
  Widget screen(
    String label,
    List<Widget> Function() content, {
    Widget? heading,
    List<Widget>? actions,
    bool shell = false,
    bool login = false,
    Future<void> Function()? refresh,
  }) {
    final visible = state == ViewState.ready;
    final tabs = shell && visible ? data.tabs.where(has).toList() : <PageId>[];
    Widget body = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: EdgeInsets.all(login && visible ? 0 : 16),
            child: StateViews(
              state,
              () {
                if (retryLoad != null) {
                  run(retryLoad!, loading: true);
                } else {
                  setState(() => state = ViewState.ready);
                }
              },
              (_) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  ...content(),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          error!,
                          style: TextStyle(color: context.colors.error),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: login
          ? null
          : AdikaAppBar(
              label,
              heading: visible ? heading : null,
              actions: visible ? actions : null,
            ),
      body: SafeArea(
        child: refresh == null
            ? body
            : RefreshIndicator(onRefresh: refresh, child: body),
      ),
      bottomNavigationBar: tabs.length >= 2 && tabs.contains(page)
          ? AdikaBottomNav(
              tabs.map((id) {
                final item = destination(id);
                return (
                  icon: item.icon,
                  name: switch (id) {
                    PageId.history => 'Absen',
                    PageId.finance => 'Keuangan',
                    _ => item.name,
                  },
                );
              }).toList(),
              tabs.indexOf(page),
              (i) {
                if (tabs[i] != page) {
                  open(
                    tabs[i],
                    reset: tabs[i] == PageId.home,
                    replace: page != PageId.home,
                  );
                }
              },
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (state == ViewState.forbidden) return screen('Adika', () => []);
    return switch (page) {
      PageId.login => login(),
      PageId.otp => otp(),
      PageId.company => companyPicker(),
      PageId.home => home(),
      PageId.capture => capture(),
      PageId.history => history(),
      PageId.assist => assist(),
      PageId.request => request(),
      PageId.approvals => approvals(),
      PageId.team => team(),
      PageId.finance || PageId.slip => finance(),
      PageId.notifications => notifications(),
      PageId.profile => profile(),
      PageId.complaint => complaint(),
      PageId.report => publicForm(),
      PageId.receipt => receipt(),
      PageId.tracking => tracking(),
    };
  }
}
