import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/adika_colors.dart';

extension Design on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  InkPair tone(Tone t) => Theme.of(this).extension<StatusColorScheme>()![t];
}

class CurrencyText extends Text {
  CurrencyText(int value, {super.key, super.style}) : super(format(value));
  static String format(int value) =>
      'Rp ${NumberFormat.decimalPattern("id_ID").format(value)}';
}

class DateText extends Text {
  DateText(DateTime date, {super.key, super.style}) : super(format(date));
  static String format(DateTime date, [String pattern = 'dd MMM yyyy']) =>
      DateFormat(
        pattern,
        'id_ID',
      ).format(date.toUtc().add(const Duration(hours: 7)));
}

class Panel extends StatelessWidget {
  const Panel(
    this.children, {
    super.key,
    this.fill,
    this.border,
    this.padding = 16,
  });
  final List<Widget> children;
  final Color? fill, border;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: fill ?? context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border ?? context.colors.outlineVariant),
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(16, 37, 63, .045),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, [this.tone = Tone.success, Key? key])
    : super(key: key);
  final String label;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final pair = context.tone(tone);
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: pair.bg,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: context.type.labelMedium!.copyWith(color: pair.fg),
          ),
        ),
      ),
    );
  }
}

class AdikaAppBar extends AppBar {
  AdikaAppBar(
    String label, {
    super.key,
    super.actions,
    super.bottom,
    Widget? heading,
  }) : super(title: heading ?? Text(label), toolbarHeight: 68);
}

class CompanySwitcherPill extends StatelessWidget {
  const CompanySwitcherPill(this.label, this.open, {super.key});
  final String label;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: open,
    style: TextButton.styleFrom(
      backgroundColor: Colors.white12,
      foregroundColor: Colors.white,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        const Icon(Icons.expand_more),
      ],
    ),
  );
}

typedef Destination = ({String name, IconData icon});

class AdikaBottomNav extends NavigationBar {
  AdikaBottomNav(
    List<Destination> tabs,
    int index,
    ValueChanged<int> change, {
    super.key,
  }) : super(
         selectedIndex: index,
         onDestinationSelected: change,
         destinations: [
           for (final tab in tabs)
             NavigationDestination(icon: Icon(tab.icon), label: tab.name),
         ],
       );
}

class MenuGridTile extends StatelessWidget {
  const MenuGridTile(this.item, this.open, {super.key});
  final Destination item;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.primaryContainer,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Column(
          spacing: 8,
          children: [
            Icon(item.icon, color: context.colors.primary),
            Text(
              item.name,
              textAlign: TextAlign.center,
              style: context.type.labelMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

class ShiftActionCard extends StatelessWidget {
  const ShiftActionCard(this.title, this.badge, this.action, {super.key});
  final String title;
  final Widget badge, action;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Panel([Text(title, style: context.type.titleMedium), badge, action]),
      Positioned(
        left: 0,
        top: 16,
        bottom: 16,
        child: Container(width: 4, color: AdikaColors.brandTeal),
      ),
    ],
  );
}

class OfflineQueueBanner extends StatelessWidget {
  const OfflineQueueBanner(this.count, this.sync, {super.key});
  final int count;
  final VoidCallback? sync;
  @override
  Widget build(BuildContext context) => Panel([
    Text(
      '$count absen menunggu sinkronisasi',
      style: TextStyle(color: context.tone(Tone.warning).fg),
    ),
    if (sync != null)
      OutlinedButton.icon(
        onPressed: sync,
        icon: const Icon(Icons.sync),
        label: const Text('Sinkron'),
      ),
  ], fill: context.tone(Tone.warning).bg);
}

class SelfieCameraOverlay extends StatelessWidget {
  const SelfieCameraOverlay(this.preview, {super.key});
  final Widget preview;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: AspectRatio(
      aspectRatio: 3 / 4,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: AdikaColors.brandNavyLight, child: preview),
          CustomPaint(painter: _Guide()),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Posisikan wajah di dalam area',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Guide extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdikaColors.darkTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var i = 0; i < 48; i++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(size.width * .5, size.height * .45),
          width: size.width * .72,
          height: size.height * .68,
        ),
        i * math.pi / 24,
        .082,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Guide oldDelegate) => false;
}

class GpsCheckRow extends StatelessWidget {
  const GpsCheckRow(this.label, this.ok, {super.key});
  final String label;
  final bool ok;
  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Icon(
        ok ? Icons.check_circle_outline : Icons.error_outline,
        semanticLabel: ok ? 'Siap' : 'Periksa',
        color: ok ? context.colors.primary : context.colors.error,
      ),
      Expanded(child: Text(label)),
    ],
  );
}

class QuotaProgressCard extends StatelessWidget {
  const QuotaProgressCard(this.used, this.limit, {super.key});
  final int used, limit;
  @override
  Widget build(BuildContext context) => Panel(
    [
      const Text('Kuota bulan ini'),
      Text('$used / $limit Hari Unik', style: context.type.headlineSmall),
      LinearProgressIndicator(value: limit > 0 ? used / limit : 0),
      const Text('Masuk dan pulang di hari yang sama dihitung satu hari.'),
    ],
    fill: context.colors.primaryContainer,
    border: context.colors.primary,
  );
}

class FinanceSummaryCard extends StatelessWidget {
  const FinanceSummaryCard(this.title, this.amount, this.badge, {super.key});
  final String title;
  final int amount;
  final Widget badge;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(
        colors: [AdikaColors.brandNavy, AdikaColors.brandNavyLight],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(title, style: const TextStyle(color: Colors.white)),
        CurrencyText(
          amount,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        badge,
      ],
    ),
  );
}

class StatusStepper extends StatelessWidget {
  const StatusStepper(this.steps, this.current, {super.key});
  final List<String> steps;
  final int current;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Divider(
                color: i > 0 && i <= current ? context.colors.primary : null,
                thickness: 2,
              ),
            ),
            CircleAvatar(
              radius: 12,
              backgroundColor: i <= current
                  ? context.colors.primary
                  : context.colors.surfaceContainerHighest,
              child: Icon(
                i < current ? Icons.done : Icons.circle,
                size: 14,
                color: i <= current
                    ? context.colors.onPrimary
                    : context.colors.onSurface,
              ),
            ),
            Expanded(
              child: Divider(
                color: i < current ? context.colors.primary : null,
                thickness: 2,
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          for (final s in steps)
            Expanded(
              child: Text(
                s,
                textAlign: TextAlign.center,
                style: context.type.labelMedium,
              ),
            ),
        ],
      ),
    ],
  );
}

class PhotoProofGrid extends StatelessWidget {
  const PhotoProofGrid(this.photos, this.add, this.limit, this.mb, {super.key});
  final List<Widget> photos;
  final VoidCallback? add;
  final int limit, mb;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final photo in photos)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(dimension: 84, child: photo),
            ),
          if (add != null && photos.length < limit)
            SizedBox.square(
              dimension: 84,
              child: OutlinedButton(
                onPressed: add,
                child: const Icon(
                  Icons.add_a_photo_outlined,
                  semanticLabel: 'Tambah bukti',
                ),
              ),
            ),
        ],
      ),
      Text(
        'Maks. $limit foto • $mb MB per foto',
        style: context.type.bodySmall,
      ),
    ],
  );
}

enum ViewState { ready, loading, empty, error, forbidden, pending }

class StateViews extends StatelessWidget {
  const StateViews(this.state, this.retry, this.content, {super.key});
  final ViewState state;
  final VoidCallback retry;
  final WidgetBuilder content;
  @override
  Widget build(BuildContext context) => switch (state) {
    ViewState.ready => content(context),
    ViewState.loading => Column(
      spacing: 16,
      children: [
        for (final h in [64.0, 144.0, 96.0])
          Container(
            height: h,
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
      ],
    ),
    ViewState.empty => const Panel([
      Icon(Icons.inbox_outlined),
      Center(child: Text('Belum ada data')),
    ]),
    ViewState.error => Panel([
      const Text('Data gagal dimuat.'),
      OutlinedButton(onPressed: retry, child: const Text('Coba lagi')),
    ]),
    ViewState.forbidden => const Panel([
      Icon(Icons.lock_outline),
      Center(child: Text('403 • Akses ditolak')),
    ]),
    ViewState.pending => const Panel([
      Center(child: CircularProgressIndicator()),
      FilledButton(onPressed: null, child: Text('Sedang diproses')),
    ]),
  };
}

Future<bool> confirmSheet(BuildContext context, String title) async =>
    await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: c.type.titleMedium),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Konfirmasi'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    ) ??
    false;
