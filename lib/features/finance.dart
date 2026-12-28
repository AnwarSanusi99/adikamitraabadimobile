part of '../main.dart';

extension _Finance on _ScreenState {
  Widget finance() {
    final payroll = page == PageId.slip;
    return screen(
      payroll ? 'Slip Gaji' : 'Keuangan Pribadi',
      () => [
        if (has(PageId.finance) && has(PageId.slip))
          segments(['Kasbon', 'Slip Gaji'], payroll ? 1 : 0, (i) {
            if ((i == 1) != payroll) {
              open(i == 1 ? PageId.slip : PageId.finance, replace: true);
            }
          }),
        if (payroll) ...salary() else ...loans(),
      ],
      shell: true,
    );
  }

  List<Widget> loans() {
    final l = data.loan;
    final amount = int.tryParse(value('Nominal rupiah')) ?? 0;
    final term = int.tryParse(choice ?? '');
    final eligible = !l.overdue && l.available > 0;
    return [
      FinanceSummaryCard(
        'Sisa limit kasbon',
        l.available,
        StatusBadge(
          'Plafon ${CurrencyText.format(l.ceiling)} • ${data.labels[l.overdue ? "overdue" : "clear"]?.label}',
          l.overdue ? Tone.danger : Tone.success,
        ),
      ),
      note(
        'Pengajuan menunggu mereservasi ${CurrencyText.format(l.reserved)} dari limit.',
      ),
      if (l.id.isNotEmpty)
        Panel([
          title('Kasbon Aktif • ${l.id}'),
          badge(l.stage),
          Text('Cicilan ${l.paid} dari ${l.total} bulan'),
          LinearProgressIndicator(value: l.total > 0 ? l.paid / l.total : 0),
          note('Potongan payroll per bulan'),
          CurrencyText(l.deduction, style: context.type.titleMedium),
          if (allows(ActionId.settle))
            TextButton(
              onPressed: () async {
                if (await confirmSheet(
                  context,
                  'Ajukan pelunasan awal untuk dikonfirmasi keuangan?',
                )) {
                  await run(() async {
                    await data.settle();
                    message('Menunggu konfirmasi keuangan.');
                  });
                }
              },
              child: const Text('Ajukan Pelunasan Awal →'),
            ),
        ]),
      if (!eligible)
        Text(
          l.overdue
              ? 'Lunasi tunggakan terlebih dahulu.'
              : 'Limit tidak tersedia.',
        ),
      if (allows(ActionId.borrow)) ...[
        if (selected == 0)
          button(
            'Ajukan Kasbon Baru',
            eligible ? () => redraw(() => selected = 1) : null,
            icon: Icons.add,
          )
        else
          Panel([
            input(
              'Nominal rupiah',
              digits: true,
              changed: (_) => redraw(() {}),
            ),
            if (amount > l.available)
              Text(
                'Melebihi sisa limit.',
                style: TextStyle(color: context.colors.error),
              ),
            dropdown(
              'Cicilan (bulan)',
              l.terms.map((e) => '$e').toList(),
              choice,
              (s) => redraw(() => choice = s),
            ),
            button(
              'Kirim Pengajuan',
              !eligible || amount <= 0 || amount > l.available || term == null
                  ? null
                  : () async {
                      if (await confirmSheet(
                        context,
                        'Ajukan ${CurrencyText.format(amount)} untuk $term bulan?',
                      )) {
                        await run(() async {
                          await data.borrow(amount, term);
                          if (mounted) {
                            selected = 0;
                            field('Nominal rupiah').clear();
                            message('Pengajuan simulasi menunggu persetujuan.');
                          }
                        });
                      }
                    },
            ),
          ]),
      ],
      if (has(PageId.approvals))
        TextButton(
          onPressed: () => open(PageId.approvals),
          child: const Text('Antrean Persetujuan'),
        ),
    ];
  }

  List<Widget> salary() {
    if (data.slips.isEmpty) {
      return [
        const Panel([Text('Belum ada data')]),
      ];
    }
    final slip = data.slips[selected];
    return [
      dropdown(
        'Periode',
        data.slips.map((s) => s.period).toList(),
        slip.period,
        (v) => redraw(
          () => selected = data.slips.indexWhere((e) => e.period == v),
        ),
      ),
      FinanceSummaryCard(
        'Gaji Bersih (Take Home Pay)',
        slip.net,
        badge(slip.status),
      ),
      Panel([
        for (final (label, items) in [
          ('Pendapatan', slip.earnings),
          ('Potongan', slip.deductions),
        ]) ...[
          title(label),
          for (final row in items.entries)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(row.key),
                CurrencyText(
                  row.value,
                  style: TextStyle(
                    color: row.value < 0 ? context.colors.error : null,
                  ),
                ),
              ],
            ),
          const Divider(),
        ],
      ]),
      if (allows(ActionId.download)) ...[
        button(
          'Unduh PDF Slip Gaji',
          () => run(() async {
            await data.download(slip.period);
            message('Simulasi unduhan • Tidak ada berkas disimpan.');
          }),
          icon: Icons.download_outlined,
        ),
        note('Tautan aman berlaku ${data.linkMinutes} menit.'),
      ],
    ];
  }
}
