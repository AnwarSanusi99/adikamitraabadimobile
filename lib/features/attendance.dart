part of '../main.dart';

Destination destination(PageId id) => switch (id) {
  PageId.home => (name: 'Beranda', icon: Icons.home_outlined),
  PageId.history => (name: 'Riwayat', icon: Icons.history),
  PageId.request => (name: 'Pengajuan', icon: Icons.assignment_outlined),
  PageId.finance => (
    name: 'Kasbon',
    icon: Icons.account_balance_wallet_outlined,
  ),
  PageId.slip => (name: 'Slip Gaji', icon: Icons.receipt_long_outlined),
  PageId.assist => (name: 'Bantuan Absen', icon: Icons.support_agent),
  PageId.complaint => (name: 'Komplain', icon: Icons.forum_outlined),
  PageId.team => (name: 'Pantauan Tim', icon: Icons.groups_outlined),
  PageId.approvals => (name: 'Persetujuan', icon: Icons.fact_check_outlined),
  PageId.notifications => (name: 'Notifikasi', icon: Icons.notifications_none),
  PageId.profile => (name: 'Profil', icon: Icons.person_outline),
  _ => throw ArgumentError('Tujuan menu tidak didukung'),
};

extension _Attendance on _ScreenState {
  String get captureTitle =>
      allows(ActionId.checkIn) ? 'Absen Masuk' : 'Absen Pulang';
  Widget get companyPill =>
      CompanySwitcherPill(data.company.name, chooseCompany);
  Widget home() {
    final all = data.menu.where(has).toList();
    final menu = all.take(6).toList();
    final unread = data.notices.where((n) => !n.read).length;
    return screen(
      'Beranda',
      () => [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text('Halo, ${data.name}', style: context.type.headlineSmall),
            note('${data.company.roles.join(" • ")}  /  ${data.company.site}'),
          ],
        ),
        ShiftActionCard(
          data.shift,
          badge(
            data.sensor == Sensor.offline
                ? 'offline'
                : data.queued > 0
                ? 'waiting'
                : 'online',
          ),
          has(PageId.capture) &&
                  (allows(ActionId.checkIn) || allows(ActionId.checkOut))
              ? button(
                  captureTitle,
                  () => open(PageId.capture),
                  icon: Icons.camera_alt_outlined,
                )
              : const Text('Tidak ada aksi absensi saat ini.'),
        ),
        Row(
          children: [
            Expanded(child: title('Menu Utama')),
            if (all.length > 6)
              TextButton(
                onPressed: () async {
                  final next = await showModalBottomSheet<PageId>(
                    context: context,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (sheet) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(16),
                        children: [
                          title('Semua menu'),
                          for (final id in all)
                            ListTile(
                              leading: Icon(
                                destination(id).icon,
                                color: context.colors.primary,
                              ),
                              title: Text(destination(id).name),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.pop(sheet, id);
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                  if (next != null) {
                    open(next);
                  }
                },
                child: const Text('Lihat semua'),
              ),
          ],
        ),
        if (menu.isEmpty)
          StateViews(ViewState.empty, () {}, (_) => const SizedBox())
        else
          LayoutBuilder(
            builder: (c, box) {
              final columns = MediaQuery.textScalerOf(c).scale(12) > 18 ? 2 : 3;
              return Column(
                spacing: 12,
                children: [
                  for (int i = 0; i < menu.length; i += columns)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          for (int j = i; j < i + columns; j++)
                            Expanded(
                              child: j >= menu.length
                                  ? const SizedBox()
                                  : MenuGridTile(
                                      destination(menu[j]),
                                      () => open(menu[j]),
                                    ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        if (has(PageId.notifications)) ...[
          title('Aktivitas Terbaru'),
          for (final n in data.notices.take(2)) noticeTile(n),
        ],
      ],
      heading: companyPill,
      actions: [
        if (has(PageId.notifications))
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => open(PageId.notifications),
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications_none),
            ),
          ),
      ],
      shell: true,
    );
  }

  Widget capture() {
    final denied = data.sensor == Sensor.denied;
    final near = data.distance <= data.radius;
    final accurate = data.accuracy <= data.maxAccuracy;
    final offline = data.sensor == Sensor.offline;
    return screen(
      captureTitle,
      () => [
        StatusBadge(
          '${DateText.format(data.now, "HH:mm")} WIB • Simulasi',
          Tone.info,
        ),
        if (denied)
          Panel([
            const Text(
              'Izin kamera atau lokasi ditolak. Aktifkan akses di pengaturan perangkat.',
            ),
            button(
              'Buka Pengaturan',
              () => message('Pratinjau tidak mengubah izin perangkat.'),
            ),
          ])
        else ...[
          const SelfieCameraOverlay(
            Icon(
              Icons.person_rounded,
              size: 188,
              color: Colors.white38,
              semanticLabel: 'Simulasi kamera depan',
            ),
          ),
          Panel([
            GpsCheckRow(
              '${data.company.site} • ${data.distance} m / ${data.radius} m',
              near,
            ),
            GpsCheckRow(
              'Akurasi GPS ${data.accuracy} m • maks. ${data.maxAccuracy} m',
              accurate,
            ),
            GpsCheckRow(
              offline
                  ? 'Offline • Hanya antrean simulasi'
                  : 'Antrean simulasi siap',
              true,
            ),
          ]),
          if (!near || !accurate)
            Text(
              !near
                  ? 'Di luar radius lokasi kerja.'
                  : 'Akurasi GPS belum memadai.',
              style: TextStyle(color: context.colors.error),
            ),
          note(
            'Kamera dan GPS disimulasikan. Verifikasi wajah belum aktif. Data akan ditinjau.',
          ),
          if (allows(ActionId.checkIn) || allows(ActionId.checkOut))
            button(
              'Kirim $captureTitle',
              () => run(() async {
                await data.capture();
                if (mounted) {
                  if (has(PageId.history)) {
                    open(PageId.history, replace: true);
                  } else {
                    Navigator.pop(context);
                  }
                }
              }),
            ),
        ],
      ],
    );
  }

  Widget queueBanner() => OfflineQueueBanner(
    data.queued,
    allows(ActionId.sync)
        ? () => run(() async {
            await data.sync();
            if (page == PageId.history) {
              events = await data.history(date ?? data.now, 0);
            }
          })
        : null,
  );
  Widget history() => screen(
    'Riwayat Absensi',
    () => [
      dropdown(
        'Bulan',
        [for (final m in data.months) DateText.format(m, 'MMMM yyyy')],
        DateText.format(date ?? data.now, 'MMMM yyyy'),
        (s) {
          date = data.months.firstWhere(
            (m) => DateText.format(m, 'MMMM yyyy') == s,
          );
          reload();
        },
      ),
      if (data.queued > 0) queueBanner(),
      if (events.isEmpty) const Panel([Text('Belum ada data')]),
      for (final e in events)
        Panel([
          DateText(e.day, style: context.type.titleSmall),
          Text(e.shift),
          note(e.times),
          badge(e.status),
          if (allows(ActionId.detail))
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Detail kejadian'),
              children: [
                Text(
                  'Kejadian • ${DateText.format(e.day, "dd MMM yyyy HH:mm")} WIB\nDiterima server • ${e.received ?? "Belum diterima"}\nSumber • ${e.source}\nVersi aturan • ${e.version}',
                ),
              ],
            ),
        ]),
      if (events.isNotEmpty)
        OutlinedButton(
          onPressed: () => run(() async {
            final next = await data.history(date ?? data.now, events.length);
            if (next.isEmpty) {
              message('Semua data sudah ditampilkan.');
            } else {
              events.addAll(next);
            }
          }),
          child: const Text('Muat lagi'),
        ),
    ],
    shell: true,
    refresh: () => run(() async {
      events = await data.history(date ?? data.now, 0);
    }, loading: true),
  );
}
