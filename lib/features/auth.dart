part of '../main.dart';

extension _Auth on _ScreenState {
  Future<void> enter() async {
    final list = await api.memberships();
    if (list.isEmpty) {
      state = ViewState.empty;
      return;
    }
    if (list.length == 1) {
      await switchTo(list.first, list);
      return;
    }
    open(PageId.company, companies: list, reset: true);
  }

  Future<void> switchTo(Company company, List<Company> list) async {
    final workspace = await api.open(company.id);
    if (workspace.company.id != company.id) throw const ApiFailure(403);
    open(PageId.home, space: workspace, companies: list, reset: true);
  }

  Widget login() => screen(
    'Adika',
    () => [
      Stack(
        children: [
          Container(
            height: 256,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AdikaColors.brandNavy, AdikaColors.brandNavyLight],
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.elliptical(320, 64),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 68, 20, 0),
            child: Column(
              spacing: 44,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'ADIKA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 5,
                            ),
                          ),
                          Text(
                            'PT Adika Mitra Abadi',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AutofillGroup(
                  child: Panel([
                    Text('Masuk ke Akun', style: context.type.headlineSmall),
                    note('Akun demo • Gunakan demo untuk kedua kolom.'),
                    input(
                      'Username',
                      icon: Icons.person_outline,
                      hints: [AutofillHints.username],
                    ),
                    input(
                      'Kata Sandi',
                      icon: Icons.lock_outline,
                      secret: hide,
                      hints: [AutofillHints.password],
                      suffix: IconButton(
                        tooltip: hide
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        onPressed: () => redraw(() => hide = !hide),
                        icon: Icon(
                          hide
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => message(
                          'Hubungi admin PT untuk verifikasi dan pemulihan akun.',
                        ),
                        child: const Text('Lupa Kata Sandi?'),
                      ),
                    ),
                    button('Masuk', () {
                      if (value('Username').isEmpty ||
                          value('Kata Sandi').isEmpty) {
                        fail('Isi username dan kata sandi.');
                        return;
                      }
                      run(() async {
                        final next = await api.login(
                          value('Username'),
                          field('Kata Sandi').text,
                        );
                        if (!mounted) return;
                        field('Kata Sandi').clear();
                        if (next == Challenge.authenticated) {
                          await enter();
                        } else {
                          open(PageId.otp, challenge: next);
                        }
                      });
                    }),
                  ], padding: 20),
                ),
              ],
            ),
          ),
        ],
      ),
      Center(child: note('Jaga kerahasiaan kode masuk Anda • v0.1.0')),
      TextButton.icon(
        onPressed: () => open(PageId.report, qr: 'demo'),
        icon: const Icon(Icons.qr_code),
        label: const Text('Lapor tanpa login'),
      ),
    ],
    login: true,
  );
  Widget otp() => screen(
    'Verifikasi 2FA',
    () => [
      const SizedBox(height: 20),
      Center(
        child: CircleAvatar(
          radius: 40,
          backgroundColor: context.colors.primaryContainer,
          child: Icon(
            Icons.shield_outlined,
            size: 40,
            color: context.colors.primary,
          ),
        ),
      ),
      Text(
        recovery ? 'Kode Pemulihan' : 'Masukkan Kode Authenticator',
        textAlign: TextAlign.center,
        style: context.type.headlineSmall,
      ),
      if (widget.challenge == Challenge.enroll) ...[
        const Icon(
          Icons.qr_code_2,
          size: 116,
          semanticLabel: 'Contoh visual QR, tidak dapat dipindai',
        ),
        const Text('Simulasi aktivasi pertama • QR hanya ditampilkan sekali.'),
      ],
      if (recovery)
        input('Kode pemulihan')
      else ...[
        const Text(
          'Masukkan 6 digit dari Google Authenticator. Untuk demo, gunakan 123456.',
          textAlign: TextAlign.center,
        ),
        const StatusBadge('Wajib untuk Admin, HR & Keuangan', Tone.info),
        Stack(
          alignment: Alignment.center,
          children: [
            Row(
              spacing: 6,
              children: [
                for (int i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      alignment: Alignment.center,
                      height: 64,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: value('otp').length == i
                              ? context.colors.primary
                              : context.colors.outline,
                        ),
                      ),
                      child: Text(
                        value('otp').length > i ? '•' : '',
                        style: context.type.headlineSmall,
                      ),
                    ),
                  ),
              ],
            ),
            Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                controller: field('otp'),
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(
                  labelText: 'Kode verifikasi 6 digit',
                ),
                onChanged: (_) => redraw(() {}),
              ),
            ),
          ],
        ),
      ],
      button('Verifikasi & Lanjutkan', () {
        final code = value(recovery ? 'Kode pemulihan' : 'otp');
        if (code.isEmpty || (!recovery && code.length != 6)) {
          fail('Lengkapi kode verifikasi.');
          return;
        }
        run(() async {
          await api.verify(code, recovery: recovery);
          if (mounted) {
            field('otp').clear();
            field('Kode pemulihan').clear();
            await enter();
          }
        });
      }),
      if (widget.challenge != Challenge.enroll)
        TextButton(
          onPressed: () => redraw(() {
            error = null;
            recovery = !recovery;
          }),
          child: Text(
            recovery
                ? 'Gunakan Authenticator'
                : 'Gunakan Kode Pemulihan (Recovery)',
          ),
        ),
    ],
  );
  Widget companyPicker() => screen(
    'Pilih Perusahaan',
    () => [
      title('Terdaftar di ${widget.companies.length} PT'),
      for (final (i, company) in widget.companies.indexed)
        Semantics(
          selected: selected == i,
          button: true,
          child: InkWell(
            onTap: () => redraw(() => selected = i),
            child: Panel([
              Row(
                children: [
                  Expanded(child: title(company.name)),
                  Icon(
                    selected == i ? Icons.check_circle : Icons.circle_outlined,
                    color: context.colors.primary,
                  ),
                ],
              ),
              StatusBadge(company.id),
              note('${company.site} • ${company.roles.join(", ")}'),
            ], border: selected == i ? context.colors.primary : null),
          ),
        ),
      note('Data absensi, pengajuan, dan keuangan terpisah per PT.'),
      button(
        'Masuk ke PT Terpilih',
        () => run(() => switchTo(widget.companies[selected], widget.companies)),
      ),
      TextButton(
        onPressed: () => run(() async {
          await api.logout();
          open(PageId.login, reset: true);
        }),
        child: const Text('Kembali ke login'),
      ),
    ],
  );
  Future<void> chooseCompany() async {
    final chosen = await showModalBottomSheet<Company>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final pt in widget.companies)
              ListTile(
                title: Text(pt.name),
                subtitle: Text(pt.site),
                selected: pt.id == data.company.id,
                onTap: () => Navigator.pop(c, pt),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted && chosen.id != data.company.id) {
      await run(() => switchTo(chosen, widget.companies));
    }
  }
}
