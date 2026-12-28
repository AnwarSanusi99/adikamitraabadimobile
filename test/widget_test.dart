import 'package:adika_mobile/app/theme/adika_colors.dart';
import 'package:adika_mobile/app/theme/adika_theme.dart';
import 'package:adika_mobile/core/gateway.dart';
import 'package:adika_mobile/core/widgets/catalog.dart';
import 'package:adika_mobile/demo.dart';
import 'package:adika_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tap(WidgetTester t, String label) async {
  final finder = find.text(label).first;
  await t.ensureVisible(finder);
  await t.pump(const Duration(milliseconds: 400));
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pump(const Duration(milliseconds: 400));
  await t.pumpAndSettle();
}

Widget showcase(Widget child, {bool dark = false, double scale = 1}) =>
    MaterialApp(
      theme: adikaTheme(dark),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child,
      ),
    );
void main() {
  testWidgets('Tema awal tetap terang saat perangkat gelap', (t) async {
    final platform = t.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    await t.pumpWidget(Adika(DemoGateway()));
    expect(
      Theme.of(t.element(find.byType(Screen))).brightness,
      Brightness.light,
    );
  });

  for (final dark in [false, true]) {
    test('Kontras status dan tombol • dark=$dark', () {
      final theme = adikaTheme(dark);
      void check(Color a, Color b) {
        final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
        expect(x > y ? x / y : y / x, greaterThanOrEqualTo(4.5));
      }

      check(theme.colorScheme.primary, theme.colorScheme.onPrimary);
      for (final t in Tone.values) {
        final pair = theme.extension<StatusColorScheme>()![t];
        check(pair.fg, pair.bg);
      }
    });
  }
  testWidgets('StateViews • retry, empty, loading, pending, forbidden', (
    t,
  ) async {
    var retries = 0;
    for (final state in ViewState.values) {
      await t.pumpWidget(
        showcase(
          Scaffold(
            body: StateViews(
              state,
              () => retries++,
              (_) => const Text('rahasia'),
            ),
          ),
        ),
      );
      expect(
        find.text('rahasia'),
        state == ViewState.ready ? findsOneWidget : findsNothing,
      );
      if (state == ViewState.pending) {
        expect(
          t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
      }
      if (state == ViewState.error) {
        await t.tap(find.text('Coba lagi'));
      }
    }
    expect(retries, 1);
  });
  for (final (width, height, scale, dark) in [
    (360, 760, 1.0, false),
    (375, 812, 2.0, true),
    (812, 375, 1.0, true),
    (1024, 768, 1.0, false),
    (768, 1024, 1.0, true),
  ]) {
    testWidgets('Semua layar • $width × $height', (t) async {
      await t.binding.setSurfaceSize(Size(width.toDouble(), height.toDouble()));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final api = DemoGateway();
      final space = DemoWorkspace(companies.first, Sensor.ready);
      final f = DemoReport();
      final sent = f.send(f.categories.first, 'Lampu mati', '', 0, true);
      await t.pump(const Duration(seconds: 1));
      final response = await sent;
      final ticket = await f.track(response.token);
      for (final page in PageId.values) {
        await t.pumpWidget(
          showcase(
            Screen(
              api,
              page,
              key: ValueKey(page),
              companies: companies,
              space: space.access.contains(page) ? space : null,
              report: f,
              qr: 'demo',
              receipt: response,
              ticket: ticket,
            ),
            dark: dark,
            scale: scale,
          ),
        );
        await t.pump(const Duration(milliseconds: 400));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: page.name);
      }
    });
  }
  testWidgets('Login, OTP, pilih PT, absen masuk, riwayat', (t) async {
    await t.pumpWidget(Adika(DemoGateway()));
    await t.enterText(find.byType(TextField).first, 'demo');
    await t.enterText(find.byType(TextField).last, 'contoh');
    await tap(t, 'Masuk');
    await t.enterText(find.byType(TextField), '123456');
    await tap(t, 'Verifikasi & Lanjutkan');
    await tap(t, 'Masuk ke PT Terpilih');
    await tap(t, 'Absen Masuk');
    await tap(t, 'Kirim Absen Masuk');
    expect(find.text('Perlu Tinjau'), findsWidgets);
    await tap(t, 'Sinkron');
    expect(find.text('Antre Offline'), findsNothing);
  });
  testWidgets('PT kedua tanpa aksi unduh dan tanpa akses tim', (t) async {
    final api = DemoGateway();
    final space = DemoWorkspace(companies.last, Sensor.ready);
    await t.pumpWidget(showcase(Screen(api, PageId.slip, space: space)));
    expect(find.text('Unduh PDF Slip Gaji'), findsNothing);
    expect(find.text('Rp 6.850.000'), findsOneWidget);
    await t.pumpWidget(
      showcase(Screen(api, PageId.team, key: UniqueKey(), space: space)),
    );
    expect(find.textContaining('403'), findsOneWidget);
    expect(find.text('Ayu Lestari'), findsNothing);
  });
  testWidgets('Kasbon tersembunyi dari menu dan halaman slip tetap tersedia', (
    t,
  ) async {
    final space = DemoWorkspace(companies.first, Sensor.ready);
    await t.pumpWidget(
      showcase(Screen(DemoGateway(), PageId.home, space: space)),
    );
    expect(find.text('Kasbon'), findsNothing);
    expect(find.text('Slip Gaji'), findsOneWidget);

    await t.pumpWidget(
      showcase(Screen(DemoGateway(), PageId.slip, space: space)),
    );
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.text('Slip Gaji'), findsOneWidget);
  });
  testWidgets('QR anonim invalid dan valid', (t) async {
    await t.pumpWidget(Adika(DemoGateway(), qr: 'invalid'));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.textContaining('403'), findsOneWidget);
    await t.pumpWidget(Adika(DemoGateway(), qr: 'demo', key: UniqueKey()));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    await tap(t, 'Kirim Laporan');
    expect(find.textContaining('Lengkapi kategori'), findsOneWidget);
    await t.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await tap(t, 'Kebersihan');
    await t.enterText(find.byType(TextField).first, 'Sampah di lobi');
    await tap(t, 'Verifikasi keamanan simulasi');
    await tap(t, 'Kirim Laporan');
    await tap(t, 'Pantau Status Tiket');
    expect(find.text('Terverifikasi'), findsOneWidget);
  });
  test('Penolakan, kuota per hari, transaksi dan bukti', () async {
    final space = DemoWorkspace(companies.first, Sensor.ready);
    final invalid = throwsA(isA<ApiFailure>());
    await expectLater(space.assist('asing', false, 'Uji'), invalid);
    await space.assist('EMP-00', false, 'Uji');
    await space.assist('EMP-00', true, 'Uji');
    expect(space.members.first.used, 2);
    await expectLater(space.assist('EMP-01', false, 'Uji'), invalid);
    await space.assist('EMP-02', true, 'Uji');
    await expectLater(space.assist('EMP-03', false, 'Uji'), invalid);
    await expectLater(space.decide('REQ-01', false, ''), invalid);
    await space.borrow(space.loan.available, 2);
    expect(space.loan.available, 0);
    await expectLater(space.borrow(1, 1), invalid);
    await expectLater(space.decide(space.approvals.last.id, true, ''), invalid);
    await expectLater(space.closeTicket(0), invalid);
    await space.closeTicket(1);
    expect(space.ticket.step, 2);
    await expectLater(space.closeTicket(1), invalid);
  });

  testWidgets('Pergantian PT mengganti menu dan menghapus rute lama', (
    t,
  ) async {
    final api = DemoGateway();
    await t.pumpWidget(Adika(api));
    await t.enterText(find.byType(TextField).first, 'demo');
    await t.enterText(find.byType(TextField).last, 'demo');
    await tap(t, 'Masuk');
    await t.enterText(find.byType(TextField), '123456');
    await tap(t, 'Verifikasi & Lanjutkan');
    await tap(t, 'Masuk ke PT Terpilih');
    await tap(t, 'Lihat semua');
    await tap(t, 'Pantauan Tim');
    expect(find.text('Ayu Lestari'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await tap(t, companies.first.name);
    await tap(t, companies.last.name);
    expect(find.text('Bantuan Absen'), findsNothing);
    expect(find.text('Lihat semua'), findsNothing);
    expect(find.text(companies.last.name), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });
  testWidgets('Login 401, 429, retry dan OTP salah', (t) async {
    await t.pumpWidget(Adika(DemoGateway()));
    for (final (user, expected) in [
      ('gagal', 'Data masuk'),
      ('limit', 'Terlalu banyak'),
      ('error', 'Data gagal'),
    ]) {
      await t.enterText(find.byType(TextField).first, user);
      await t.enterText(find.byType(TextField).last, 'demo');
      await tap(t, 'Masuk');
      expect(find.textContaining(expected), findsOneWidget);
    }
    await tap(t, 'Coba lagi');
    await t.enterText(find.byType(TextField).first, 'tunggal');
    await tap(t, 'Masuk');
    await t.enterText(find.byType(TextField), '000000');
    await tap(t, 'Verifikasi & Lanjutkan');
    expect(find.textContaining('Data masuk'), findsOneWidget);
    await t.enterText(find.byType(TextField), '123456');
    await tap(t, 'Verifikasi & Lanjutkan');
    expect(find.text(companies.last.name), findsOneWidget);
  });
  testWidgets('Izin ditolak dan validasi GPS', (t) async {
    for (final (sensor, label) in [
      (Sensor.denied, 'Buka Pengaturan'),
      (Sensor.outside, 'Di luar radius'),
      (Sensor.inaccurate, 'Akurasi GPS belum'),
    ]) {
      final space = DemoWorkspace(companies.first, sensor);
      await t.pumpWidget(
        showcase(
          Screen(DemoGateway(), PageId.capture, key: UniqueKey(), space: space),
        ),
      );
      expect(find.textContaining(label), findsOneWidget);
      if (sensor == Sensor.denied) {
        expect(find.byType(SelfieCameraOverlay), findsNothing);
      }
    }
  });
  testWidgets('Bukti perbaikan dan penutupan tiket', (t) async {
    final space = DemoWorkspace(companies.first, Sensor.ready);
    await t.pumpWidget(
      showcase(Screen(DemoGateway(), PageId.complaint, space: space)),
    );
    await tap(t, 'Unggah Bukti & Selesaikan');
    expect(find.textContaining('minimal satu'), findsOneWidget);
    final add = find.bySemanticsLabel('Tambah bukti');
    await t.ensureVisible(add);
    await t.tap(add);
    await t.pumpAndSettle();
    await tap(t, 'Unggah Bukti & Selesaikan');
    await tap(t, 'Konfirmasi');
    expect(space.ticket.step, 2);
    expect(find.text('Unggah Bukti & Selesaikan'), findsNothing);
  });
}
