import 'package:adika_mobile/core/gateway.dart';
import 'package:adika_mobile/demo.dart';
import 'package:adika_mobile/main.dart';
import 'package:adika_mobile/app/theme/adika_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Pratinjau layar Adika', (tester) async {
    await tester.runAsync(() async {
      for (final (name, path) in [
        ('Plus Jakarta Sans', 'Jakarta.ttf'),
        ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
      ]) {
        final loader = FontLoader(name)..addFont(rootBundle.load(path));
        await loader.load();
      }
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final api = DemoGateway();
    final data = DemoWorkspace(companies.first, Sensor.ready);
    for (final page in [
      PageId.login,
      PageId.home,
      PageId.finance,
      PageId.profile,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('id'),
          supportedLocales: const [Locale('id')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: adikaTheme(page == PageId.profile),
          home: Screen(
            api,
            page,
            space: page == PageId.login ? null : data,
            companies: companies,
            key: ValueKey(page),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('../previews/${page.name}.png'),
      );
    }
  });
}
