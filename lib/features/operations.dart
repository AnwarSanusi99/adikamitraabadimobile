part of '../main.dart';

extension _Operations on _ScreenState {
  Future<void> chooseEmployee() async {
    String search = '';
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(
        builder: (c, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            24,
            16,
            MediaQuery.viewInsetsOf(c).bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Cari nama atau NIK',
                ),
                onChanged: (s) => update(() => search = s.toLowerCase()),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final m in data.members.where(
                      (m) => '${m.name} ${m.id}'.toLowerCase().contains(search),
                    ))
                      ListTile(
                        title: Text(m.name),
                        subtitle: Text('${m.id} • ${m.site}'),
                        onTap: () => Navigator.pop(c, m.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && id != null) {
      redraw(() {
        choice = id;
        error = null;
      });
    }
  }

  Widget assist() {
    final m = data.members.where((e) => e.id == choice).firstOrNull;
    final limit = m?.limit;
    final blocked = m == null || limit == null || m.used >= limit && !m.today;
    return screen(
      'Bantuan Absen',
      () => [
        Container(
          decoration: BoxDecoration(
            color: AdikaColors.brandNavy,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(12),
          child: companyPill,
        ),
        note(data.company.site),
        OutlinedButton.icon(
          onPressed: chooseEmployee,
          icon: const Icon(Icons.person_search_outlined),
          label: Text(
            m == null ? 'Karyawan (Scope Lokasi)' : '${m.name} • ${m.id}',
          ),
        ),
        if (m != null) ...[
          if (limit == null)
            const Text('Kuota belum dikonfigurasi')
          else
            QuotaProgressCard(m.used, limit),
          if (limit != null && blocked)
            const Text('Kuota habis untuk hari baru.'),
          if (m.today) const Text('Hari ini sudah dihitung.'),
        ],
        segments(
          ['Masuk', 'Pulang'],
          departure ? 1 : 0,
          (i) => redraw(() => departure = i == 1),
        ),
        input('Alasan Bantuan', lines: 3),
        if (allows(ActionId.assist))
          button(
            'Simpan Bantuan Absen',
            blocked
                ? null
                : () async {
                    if (value('Alasan Bantuan').isEmpty) {
                      fail('Alasan wajib diisi.');
                      return;
                    }
                    if (await confirmSheet(
                      context,
                      'Catat absen ${departure ? "pulang" : "masuk"} untuk ${m.name} hari ini?',
                    )) {
                      await run(() async {
                        await data.assist(
                          m.id,
                          departure,
                          value('Alasan Bantuan'),
                        );
                        if (mounted) {
                          field('Alasan Bantuan').clear();
                          message('Bantuan tercatat dalam simulasi.');
                        }
                      });
                    }
                  },
          ),
        note('Sumber Assisted • Dicatat oleh ${data.name}'),
      ],
    );
  }

  Future<void> pickRange() async {
    final now = data.now;
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      currentDate: now,
      initialDateRange: range,
    );
    if (result != null && mounted) {
      await run(() async {
        final days = await data.workDays(result.start, result.end);
        range = result;
        workdays = days;
      });
    }
  }

  Widget request() {
    final type = data.types.where((t) => t.label == choice).firstOrNull;
    return screen(
      'Buat Pengajuan',
      () => [
        Panel([
          note('Saldo cuti'),
          title('${data.balance} hari'),
        ], fill: context.colors.primaryContainer),
        if (has(PageId.approvals))
          OutlinedButton.icon(
            onPressed: () => open(PageId.approvals),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Antrean Persetujuan'),
          ),
        dropdown(
          'Jenis Pengajuan',
          data.types.map((t) => t.label).toList(),
          choice,
          (v) => redraw(() => choice = v),
        ),
        OutlinedButton.icon(
          onPressed: pickRange,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(
            range == null
                ? 'Pilih rentang tanggal'
                : '${DateText.format(range!.start)} – ${DateText.format(range!.end)}',
          ),
        ),
        if (range != null) StatusBadge('$workdays hari kerja'),
        input('Alasan', lines: 3),
        if (allows(ActionId.upload))
          OutlinedButton.icon(
            onPressed: () => redraw(() => attached = !attached),
            icon: const Icon(Icons.attach_file),
            label: Text(
              attached
                  ? 'Hapus lampiran contoh'
                  : 'Tambah lampiran ${type?.attachment == true ? "(wajib)" : "contoh"}',
            ),
          ),
        if (allows(ActionId.submit))
          button('Kirim Pengajuan', () {
            if (type == null ||
                range == null ||
                value('Alasan').isEmpty ||
                type.attachment && !attached) {
              fail('Lengkapi jenis, tanggal, alasan, dan lampiran wajib.');
              return;
            }
            run(() async {
              await data.submit(
                type,
                range!.start,
                range!.end,
                value('Alasan'),
                attached,
              );
              if (mounted) {
                message('Pengajuan masuk antrean simulasi.');
                if (has(PageId.approvals)) {
                  open(PageId.approvals, replace: true);
                } else {
                  range = null;
                  choice = null;
                  attached = false;
                  field('Alasan').clear();
                }
              }
            });
          }),
        if (data.approvals.any((a) => a.owner == data.nik))
          title('Riwayat saya'),
        for (final entry in data.approvals.reversed.where(
          (a) => a.owner == data.nik,
        ))
          Panel([
            title(entry.type),
            note(entry.dates),
            Text(entry.reason),
            badge(entry.status),
          ]),
      ],
      shell: true,
    );
  }

  Future<void> decide(Approval item, bool yes) async {
    var reason = '';
    if (!yes) {
      final text = await showDialog<String>(
        context: context,
        builder: (c) => StatefulBuilder(
          builder: (c, update) => AlertDialog(
            title: const Text('Tolak pengajuan'),
            content: TextField(
              decoration: const InputDecoration(labelText: 'Alasan penolakan'),
              onChanged: (s) => update(() => reason = s.trim()),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: reason.isEmpty
                    ? null
                    : () => Navigator.pop(c, reason),
                child: const Text('Tolak'),
              ),
            ],
          ),
        ),
      );
      if (text == null) return;
      reason = text;
    } else if (!await confirmSheet(
      context,
      'Setujui pengajuan ${item.name}?',
    )) {
      return;
    }
    await run(() async {
      await data.decide(item.id, yes, reason);
      message('Keputusan tercatat di riwayat.');
    });
  }

  Widget approvals() {
    final list = data.approvals.where((e) => (e.status != 'pending') == past);
    return screen(
      'Antrean Persetujuan',
      () => [
        segments(
          [
            'Menunggu (${data.approvals.where((e) => e.status == "pending").length})',
            'Riwayat',
          ],
          past ? 1 : 0,
          (i) => redraw(() => past = i == 1),
        ),
        if (list.isEmpty) const Panel([Text('Belum ada data')]),
        for (final item in list)
          Panel([
            StatusBadge(item.type, Tone.info),
            title(item.name),
            note('${item.role} • ${item.dates}'),
            Text(item.reason),
            badge(item.status),
            if (item.owner == data.nik && !past)
              note('Tidak dapat menyetujui pengajuan sendiri.'),
            if (!past)
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (allows(ActionId.reject) &&
                      item.actions.contains(ActionId.reject))
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.colors.error,
                      ),
                      onPressed: item.owner == data.nik
                          ? null
                          : () => decide(item, false),
                      child: const Text('Tolak'),
                    ),
                  if (allows(ActionId.approve) &&
                      item.actions.contains(ActionId.approve))
                    FilledButton(
                      onPressed: item.owner == data.nik
                          ? null
                          : () => decide(item, true),
                      child: const Text('Setujui'),
                    ),
                ],
              ),
          ]),
      ],
    );
  }

  Widget team() => screen(
    'Pantauan Tim',
    () => [
      dropdown(
        'Lokasi',
        ['Semua lokasi', ...data.members.map((e) => e.site).toSet()],
        location ?? 'Semua lokasi',
        (v) {
          location = v == 'Semua lokasi' ? null : v;
          reload();
        },
      ),
      OutlinedButton.icon(
        onPressed: () async {
          final d = await showDatePicker(
            context: context,
            currentDate: data.now,
            initialDate: date ?? data.now,
            firstDate: DateTime(data.now.year - 1),
            lastDate: data.now,
          );
          if (mounted && d != null) {
            date = d;
            reload();
          }
        },
        icon: const Icon(Icons.calendar_today_outlined),
        label: DateText(date ?? data.now),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final key in ['present', 'late', 'review', 'absent'])
            Chip(
              label: Text(
                '${data.labels[key]?.label ?? "—"} ${members.where((m) => m.status == key).length}',
              ),
            ),
        ],
      ),
      if (members.isEmpty) const Panel([Text('Belum ada data')]),
      for (final m in members)
        Panel([
          title(m.name),
          note('${m.site} • ${m.time}'),
          badge(m.status),
          if (m.reason != null && allows(ActionId.correct))
            TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (c) => SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Panel([
                      title('Koreksi • ${m.name}'),
                      Text('Data awal • ${m.time}'),
                      Text('Alasan • ${m.reason}'),
                      note('Audit • ${data.audit}'),
                      if (allows(ActionId.detail))
                        button('Lihat bukti • ${data.linkMinutes} menit', () {
                          Navigator.pop(c);
                          run(() async {
                            await data.proof(m.id);
                            message('Pratinjau bukti simulasi • tanpa unduhan');
                          });
                        }),
                    ]),
                  ),
                ),
              ),
              child: const Text('Tinjau Koreksi →'),
            ),
        ]),
    ],
  );
}
