import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/anggota/resident.dart';
import '../features/jadwal/content.dart';
import '../features/laporan/reports.dart';
import '../features/penjualan/sales.dart';
import '../features/setoran/setoran.dart';
import '../features/stok/overview.dart';
import '../shared/ui.dart';
import 'data.dart';
import 'theme.dart';
import 'updates.dart';
import '../shared/panduan_peran.dart';

typedef Destination = ({String label, IconData icon, Widget page});

class BankShell extends StatefulWidget {
  const BankShell({
    super.key,
    required this.profile,
    required this.signOut,
    this.simulation = false,
    this.practice,
  });
  final bool simulation;
  final VoidCallback? practice;
  final Data profile;
  final VoidCallback signOut;
  @override
  State<BankShell> createState() => _BankShellState();
}

class _BankShellState extends State<BankShell> {
  int selected = 0;
  void go(int index) => setState(() => selected = index);

  @override
  Widget build(BuildContext context) {
    final role = str(widget.profile['peran']);
    final name = str(widget.profile['nama']);
    final desktop =
        MediaQuery.sizeOf(context).width >= 1024 && role == 'bendahara';
    final simulation = widget.simulation;
    final roleLabel = switch (role) {
      'petugas' => 'Petugas timbang',
      'warga' => 'Warga',
      _ => 'Bendahara',
    };
    final List<Destination> links = switch (role) {
      'warga' => [
        (
          label: 'Beranda',
          icon: LucideIcons.house,
          page: ResidentHome(
            widget.profile,
            history: () => go(1),
            schedule: () => go(2),
          ),
        ),
        (
          label: 'Riwayat',
          icon: LucideIcons.receiptText,
          page: const Donations(resident: true),
        ),
        (
          label: 'Jadwal',
          icon: LucideIcons.calendarDays,
          page: const ResidentSchedule(),
        ),
        (
          label: 'Akun',
          icon: LucideIcons.userRound,
          page: ProfilePage(widget.profile, signOut: widget.signOut),
        ),
      ],
      'petugas' => [
        (
          label: 'Setoran',
          icon: LucideIcons.scale,
          page: DepositPage(widget.profile),
        ),
        (
          label: 'Buku sesi',
          icon: LucideIcons.bookOpen,
          page: const Donations(canCorrect: true),
        ),
        (
          label: 'Akun',
          icon: LucideIcons.userRound,
          page: ProfilePage(widget.profile, signOut: widget.signOut),
        ),
      ],
      _ => [
        (
          label: 'Ringkasan',
          icon: LucideIcons.layoutDashboard,
          page: Overview(
            stock: () => go(2),
            donations: () => go(1),
            sales: () => go(3),
            reports: () => go(5),
          ),
        ),
        (
          label: 'Buku setoran',
          icon: LucideIcons.receiptText,
          page: const Donations(),
        ),
        (
          label: 'Stok material',
          icon: LucideIcons.package,
          page: const StockPage(),
        ),
        (
          label: 'Penjualan',
          icon: LucideIcons.shoppingBag,
          page: const SalesPage(),
        ),
        (
          label: 'Koreksi',
          icon: LucideIcons.clipboardList,
          page: const CorrectionsPage(),
        ),
        (
          label: 'Laporan',
          icon: LucideIcons.chartNoAxesColumn,
          page: const ReportsPage(),
        ),
        (
          label: 'Jadwal & berita',
          icon: LucideIcons.calendarDays,
          page: const ContentPage(),
        ),
        (
          label: 'Katalog material',
          icon: LucideIcons.recycle,
          page: const CatalogPage(),
        ),
      ],
    };
    final content = KeyedSubtree(
      key: ValueKey(selected),
      child: links[selected].page,
    );
    final avatar = CircleAvatar(
      backgroundColor: const Color(0xFFDBF4E4),
      foregroundColor: forest,
      radius: 17,
      child: Text(
        name.isEmpty ? 'K' : name[0].toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    final environment = simulation
        ? 'Data simulasi'
        : appEnvironment == 'staging'
        ? 'Staging'
        : null;
    Widget navigation(BuildContext context, bool drawer) => Material(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 12, 18),
              child: Brand(),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                children: [
                  for (final (i, link) in links.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: ListTile(
                        selected: i == selected,
                        selectedTileColor: const Color(0xFFE7F7EC),
                        selectedColor: forest,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: Icon(link.icon, size: 18),
                        title: Text(
                          link.label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: i == selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          if (drawer) Navigator.pop(context);
                          go(i);
                        },
                      ),
                    ),
                  if (widget.practice != null)
                    ListTile(
                      leading: const Icon(Icons.school_outlined),
                      title: const Text('Latihan'),
                      subtitle: const Text('Terpisah dari buku RW'),
                      onTap: () {
                        if (drawer) Navigator.pop(context);
                        widget.practice!();
                      },
                    ),
                  const PanduanPeran(),
                  const UpdateButton(),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              contentPadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              leading: avatar,
              title: Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                roleLabel,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.signOut,
                  icon: const Icon(LucideIcons.logOut, size: 16),
                  label: const Text('Keluar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (desktop) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 226, child: navigation(context, false)),
            const VerticalDivider(width: 1, color: line),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 66,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(bottom: BorderSide(color: line)),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.house, size: 17, color: muted),
                        const SizedBox(width: 10),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 13,
                          color: muted,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          links[selected].label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        if (environment != null) ...[
                          StatusPill(environment, tone: 'menunggu'),
                          const SizedBox(width: 14),
                        ],
                        const SizedBox(width: 6),
                        avatar,
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final admin = role == 'bendahara';
    return Scaffold(
      appBar: AppBar(
        leading: admin
            ? Builder(
                builder: (context) => IconButton(
                  tooltip: 'Buka navigasi',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(LucideIcons.menu),
                ),
              )
            : null,
        titleSpacing: admin ? 0 : 16,
        title: const Brand(compact: true),
        actions: [
          if (!admin && widget.practice != null)
            IconButton(
              tooltip: 'Latihan',
              onPressed: widget.practice,
              icon: const Icon(Icons.school_outlined),
            ),
          if (environment != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: StatusPill(
                simulation ? 'Simulasi' : environment,
                tone: 'menunggu',
              ),
            ),
        ],
      ),
      drawer: admin
          ? Drawer(
              child: Builder(builder: (context) => navigation(context, true)),
            )
          : null,
      body: SafeArea(top: false, bottom: admin, child: content),
      bottomNavigationBar: !admin
          ? NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: go,
              destinations: [
                for (final link in links)
                  NavigationDestination(
                    icon: Icon(link.icon, size: 21),
                    label: link.label,
                  ),
              ],
            )
          : null,
    );
  }
}
