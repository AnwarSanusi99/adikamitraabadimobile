part of '../main.dart';

extension _Account on _ScreenState {
  Widget noticeTile(Notice n) => Panel(
    [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          destination(n.target).icon,
          color: context.colors.primary,
        ),
        title: title(n.title),
        subtitle: note('${n.summary} • ${n.ago}'),
        trailing: n.read
            ? null
            : Icon(
                Icons.circle,
                size: 12,
                semanticLabel: 'Belum dibaca',
                color: context.colors.primary,
              ),
        onTap: () => run(() async {
          if (!await data.canOpen(n.target) || !has(n.target)) {
            throw const ApiFailure(403);
          }
          open(n.target);
        }),
      ),
    ],
    fill: n.read ? null : context.colors.primaryContainer,
    padding: 12,
  );
  Widget notifications() => screen(
    'Notifikasi',
    () => [
      if (allows(ActionId.read))
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: data.notices.any((n) => !n.read)
                ? () => run(data.markRead)
                : null,
            icon: const Icon(Icons.done_all),
            label: const Text('Tandai Dibaca'),
          ),
        ),
      if (data.notices.isEmpty) const Panel([Text('Belum ada data')]),
      ...data.notices.map(noticeTile),
    ],
    shell: true,
  );
  Widget profile() {
    final pt = data.company;
    Widget row(IconData icon, String label, VoidCallback onTap) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
    return screen(
      'Profil & Akun',
      () => [
        Panel([
          CircleAvatar(
            radius: 32,
            child: Text(
              data.name
                  .split(' ')
                  .where((s) => s.isNotEmpty)
                  .take(2)
                  .map((s) => s.characters.first)
                  .join(),
            ),
          ),
          Text(
            data.name,
            style: context.type.headlineSmall!.copyWith(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          Text(
            'NIK ${data.nik} • ${pt.name}',
            style: const TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [for (final role in pt.roles) Chip(label: Text(role))],
          ),
        ], fill: AdikaColors.brandNavy),
        Panel([
          if (widget.companies.length > 1)
            row(
              Icons.business_outlined,
              'Ganti Perusahaan (PT)',
              chooseCompany,
            ),
          row(
            Icons.shield_outlined,
            'Keamanan & 2FA Authenticator',
            () => message(
              'Jangan bagikan kode Authenticator atau kode pemulihan.',
            ),
          ),
          if (allows(ActionId.password))
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: const Text('Ubah Kata Sandi'),
              children: [
                input('Kata sandi saat ini', secret: true),
                const SizedBox(height: 16),
                input('Kata sandi baru', secret: true),
                const SizedBox(height: 12),
                button('Simpan', () {
                  if (value('Kata sandi saat ini').isEmpty ||
                      value('Kata sandi baru').isEmpty) {
                    fail('Isi kedua kata sandi.');
                    return;
                  }
                  run(() async {
                    await data.password(
                      field('Kata sandi saat ini').text,
                      field('Kata sandi baru').text,
                    );
                    if (mounted) {
                      for (final c in fields.values) {
                        c.clear();
                      }
                      message('Simulasi selesai. Kata sandi tidak disimpan.');
                    }
                  });
                }),
              ],
            ),
          if (has(PageId.history))
            row(
              Icons.cloud_sync_outlined,
              'Antrean Offline',
              () => open(PageId.history),
            ),
          row(
            Icons.info_outline,
            'Kebijakan Privasi & Versi App',
            () => showAboutDialog(
              context: context,
              applicationName: 'Adika',
              applicationVersion: '0.1.0',
              children: const [
                Text(
                  'Gunakan data sintetis. Simulasi berjalan di memori tanpa pengiriman ke server.',
                ),
              ],
            ),
          ),
        ]),
        if (data.queued > 0) queueBanner(),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: context.colors.error,
          ),
          onPressed: () async {
            if (await confirmSheet(
              context,
              data.queued > 0
                  ? 'Masih ada ${data.queued} antrean simulasi. Keluar akun?'
                  : 'Keluar akun?',
            )) {
              await run(() async {
                await api.logout();
                open(PageId.login, reset: true);
              });
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Keluar Akun'),
        ),
      ],
      shell: true,
    );
  }
}
