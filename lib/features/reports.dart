part of '../main.dart';

extension _Reports on _ScreenState {
  Widget sample(String label) => ColoredBox(
    color: context.colors.primaryContainer,
    child: Icon(
      Icons.image_outlined,
      size: 44,
      semanticLabel: label,
      color: context.colors.primary,
    ),
  );
  Widget grid(ProofPolicy policy) => PhotoProofGrid(
    [
      for (int i = 0; i < photos; i++)
        IconButton(
          tooltip: 'Hapus bukti contoh ${i + 1}',
          onPressed: () => redraw(() => photos--),
          icon: sample('Bukti contoh ${i + 1}'),
        ),
    ],
    () => redraw(() {
      photos++;
      error = null;
    }),
    policy.limit,
    policy.mb,
  );
  List<Widget> summary(Ticket t, List<String> steps) => [
    Panel([
      title(t.number),
      StatusBadge(
        steps[t.step],
        t.step == steps.length - 1 ? Tone.success : Tone.info,
      ),
      Text(t.category),
      title(t.title),
      note('${t.location} • ${DateText.format(t.date)}'),
    ]),
    StatusStepper(steps, t.step),
  ];
  Widget complaint() {
    final t = data.ticket;
    return screen(
      'Detail Komplain',
      () => [
        ...summary(t, data.steps),
        title('Foto laporan'),
        SizedBox(height: 96, child: sample('Simulasi foto laporan')),
        if (allows(ActionId.upload) && allows(ActionId.close)) ...[
          title('Bukti perbaikan • simulasi'),
          grid(data.policy),
          button('Unggah Bukti & Selesaikan', () async {
            if (photos < 1) {
              fail('Tambahkan minimal satu bukti perbaikan.');
              return;
            }
            if (await confirmSheet(context, 'Selesaikan tiket ${t.number}?')) {
              await run(() async {
                await data.closeTicket(photos);
                message('Tiket simulasi selesai.');
              });
            }
          }),
        ],
        if (t.step == data.steps.length - 1)
          Panel([
            title('Foto Bukti Perbaikan'),
            sample('Simulasi bukti perbaikan'),
          ]),
      ],
    );
  }

  Widget publicForm() => screen('ADIKA', () {
    final f = report!;
    return [
      const StatusBadge('Lapor Tanpa Login'),
      Panel([
        const Icon(Icons.location_on_outlined),
        title(f.location),
      ], fill: context.colors.primaryContainer),
      dropdown(
        'Kategori Komplain',
        f.categories,
        choice,
        (v) => redraw(() => choice = v),
      ),
      input('Deskripsi Keluhan', lines: 3),
      title('Foto keluhan • simulasi'),
      grid(f.policy),
      input('Kontak (opsional)'),
      CheckboxListTile(
        value: captcha,
        onChanged: (v) => redraw(() => captcha = v ?? false),
        title: const Text('Verifikasi keamanan simulasi'),
      ),
      button('Kirim Laporan', () {
        if (!captcha || choice == null || value('Deskripsi Keluhan').isEmpty) {
          fail('Lengkapi kategori, deskripsi dan verifikasi.');
          return;
        }
        run(() async {
          final result = await f.send(
            choice!,
            value('Deskripsi Keluhan'),
            value('Kontak (opsional)'),
            photos,
            captcha,
          );
          open(PageId.receipt, form: f, receipt: result, replace: true);
        });
      }),
    ];
  });
  Widget receipt() => screen(
    'ADIKA',
    () => [
      Icon(Icons.check_circle, size: 76, color: context.colors.primary),
      title('Laporan Berhasil Dikirim!'),
      note('Simulasi • Petugas lokasi akan meninjau laporan.'),
      Panel([
        note('Nomor tiket'),
        title(widget.receipt!.number),
        const Divider(),
        title('Token Pelacakan Rahasia'),
        SelectableText(widget.receipt!.token),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: widget.receipt!.token));
            message('Token contoh disalin.');
          },
          icon: const Icon(Icons.copy),
          label: const Text('Salin'),
        ),
        note(
          'Simpan token ini untuk memantau progres. Jangan bagikan kepada orang lain.',
        ),
      ]),
      button(
        'Pantau Status Tiket',
        () => run(() async {
          final t = await report!.track(widget.receipt!.token);
          open(PageId.tracking, ticket: t);
        }),
      ),
    ],
  );
  Widget tracking() {
    final t = widget.ticket!;
    return screen(
      'Status Tiket',
      () => [
        ...summary(t, report!.steps),
        Panel([for (final line in t.timeline) Text(line)]),
        if (t.step == report!.steps.length - 1)
          Panel([
            title('Foto Bukti Perbaikan'),
            const StatusBadge('Terverifikasi'),
            SizedBox(height: 148, child: sample('Simulasi foto perbaikan')),
          ]),
      ],
    );
  }
}
