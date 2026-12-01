import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/data.dart';
import '../app/theme.dart';

class Brand extends StatelessWidget {
  const Brand({super.key, this.compact = false, this.inverse = false});
  final bool compact, inverse;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconTile(
        LucideIcons.recycle,
        background: inverse ? leaf : forest,
        color: inverse ? forest : Colors.white,
        size: 40,
      ),
      const SizedBox(width: 11),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bank Sampah Klasik',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: inverse ? Colors.white : ink,
              ),
            ),
            if (!compact)
              Text(
                'RW XI · Merjosari',
                style: TextStyle(fontSize: 12, color: inverse ? leaf : muted),
              ),
          ],
        ),
      ),
    ],
  );
}

class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.background = mint,
    this.color = forest,
    this.size = 40,
  });
  final IconData icon;
  final Color background, color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(11),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: size * .52, color: color),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = Colors.white,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06052819),
          blurRadius: 18,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(
    this.title,
    this.description, {
    super.key,
    this.action,
    this.eyebrow,
  });
  final String title, description;
  final String? eyebrow;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, bounds) {
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow != null) ...[
              Text(
                eyebrow!,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                  color: forest,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              title,
              style: bounds.maxWidth >= 550
                  ? style.headlineLarge
                  : style.headlineMedium,
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                description,
                style: style.bodyMedium?.copyWith(color: muted),
              ),
            ],
          ],
        );
        if (action == null) return intro;
        if (bounds.maxWidth >= 660) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: intro),
              const SizedBox(width: 16),
              action!,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [intro, const SizedBox(height: 14), action!],
        );
      },
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = 'sah'});
  final String label, tone;
  @override
  Widget build(BuildContext context) {
    final (fill, fg) = switch (tone) {
      'menunggu' ||
      'sebagian' ||
      'ditunda' => (const Color(0xFFFFF3D2), const Color(0xFF884812)),
      'ditolak' => (const Color(0xFFFEF2F2), const Color(0xFF991B1B)),
      'belum' || 'draf' || 'selesai' => (const Color(0xFFF1F5F9), muted),
      _ => (const Color(0xFFE6F6EC), forest),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

class FeedbackLine extends StatelessWidget {
  const FeedbackLine(this.message, {super.key, this.error = false});
  final String message;
  final bool error;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: error ? const Color(0xFFFFEEEE) : mint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            error ? LucideIcons.circleAlert : LucideIcons.info,
            size: 17,
            color: error ? const Color(0xFF991B1B) : forest,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: error ? const Color(0xFF991B1B) : forest),
            ),
          ),
        ],
      ),
    ),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.title,
    this.detail, {
    super.key,
    this.icon = LucideIcons.inbox,
    this.action,
  });
  final String title, detail;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Panel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          IconTile(icon, size: 48),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}

class LoadRows extends ConsumerWidget {
  const LoadRows(this.request, {super.key, required this.builder});
  final Query request;
  final Widget Function(List<Data>) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(readProvider(request))
      .when(
        data: builder,
        error: (error, _) => EmptyPanel(
          'Data belum tersedia',
          errorMessage(error),
          icon: LucideIcons.wifiOff,
          action: TextButton(
            onPressed: () => ref.invalidate(readProvider(request)),
            child: const Text('Coba lagi'),
          ),
        ),
        loading: () => const Padding(
          padding: EdgeInsets.all(30),
          child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Memuat data'),
          ),
        ),
      );
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.max = 1320});
  final List<Widget> children;
  final double max;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final inset = constraints.maxWidth >= 760 ? 30.0 : 16.0;
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(inset, inset, inset, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: max),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      );
    },
  );
}

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.side,
    this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final Widget? side;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title, style: Theme.of(context).textTheme.titleMedium),
    subtitle: Text(
      subtitle,
      style: const TextStyle(color: muted, fontSize: 12, height: 1.6),
    ),
    leading: IconTile(icon),
    trailing:
        side ??
        (onTap == null ? null : const Icon(LucideIcons.chevronRight, size: 17)),
    onTap: onTap,
    minTileHeight: 67,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  );
}

class MonthControl extends StatelessWidget {
  const MonthControl({super.key, required this.period, required this.onChange});
  final String period;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(period);
    void step(int delta) =>
        onChange(monthIso(DateTime(date.year, date.month + delta)));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Bulan sebelumnya',
            onPressed: () => step(-1),
            icon: const Icon(LucideIcons.chevronLeft, size: 17),
          ),
          Text(
            monthLabel(period),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            onPressed: () => step(1),
            icon: const Icon(LucideIcons.chevronRight, size: 17),
          ),
        ],
      ),
    );
  }
}

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> openWeb(BuildContext context, String link) async {
  final uri = Uri.tryParse(link);
  if (uri != null &&
      (uri.scheme == 'https' ||
          (uri.scheme == 'http' && appEnvironment != 'production')) &&
      await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    return;
  }
  if (context.mounted) toast(context, 'Tautan belum tersedia.');
}

String? requiredText(String? value) =>
    str(value).trim().isEmpty ? 'Wajib diisi.' : null;
String? positiveMoney(String? value) {
  final number = str(value).trim();
  if (!RegExp(r'^\d{1,16}$').hasMatch(number) ||
      BigInt.parse(number) <= BigInt.zero) {
    return 'Isi rupiah positif tanpa pemisah.';
  }
  return null;
}
