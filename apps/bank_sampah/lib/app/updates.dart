import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../shared/ui.dart';
import 'data.dart';

const _channel = MethodChannel('rw11/updates');
const _repo = 'aryapulosari-design/bank-sampah-vila-bukit-tidar';
const _branch = 'android-rw11';
const _downloadPage = 'https://github.com/$_repo/tree/$_branch';

class AndroidRelease {
  const AndroidRelease(this.version, this.code, this.sha256);
  final String version, sha256;
  final int code;

  static AndroidRelease parse(String body) {
    final json = jsonDecode(body);
    if (json is! Map ||
        json['package'] != 'org.rw11merjosari.bank_sampah' ||
        json['code'] is! int ||
        json['code'] <= 0 ||
        json['code'] > 2100000000 ||
        !RegExp(r'^\d{1,6}\.\d{1,6}\.\d{1,6}$')
            .hasMatch(str(json['version'])) ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(str(json['sha256']))) {
      throw const FormatException('Informasi versi tidak valid');
    }
    return AndroidRelease(
      json['version'],
      json['code'],
      str(json['sha256']).toLowerCase(),
    );
  }

  bool newerThan(int installed) => code > installed;
}

Future<AndroidRelease> latestRelease() async {
  final uri = Uri.https(
    'raw.githubusercontent.com',
    '/$_repo/$_branch/latest.json',
  );
  final response = await http
      .get(uri, headers: {'Cache-Control': 'no-cache'})
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw const FormatException();
  return AndroidRelease.parse(response.body);
}

class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.child,
    this.readRelease = latestRelease,
  });
  final Widget child;
  final Future<AndroidRelease> Function() readRelease;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  DateTime? lastCheck;
  bool checking = false;
  String installed = '';
  bool get enabled =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      appEnvironment == 'production';

  @override
  void initState() {
    super.initState();
    if (!enabled) return;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) check();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> check({bool manual = false}) async {
    if (!enabled) return;
    if (checking) {
      if (manual) toast(context, 'Pemeriksaan masih berlangsung.');
      return;
    }
    final now = DateTime.now();
    if (!manual &&
        lastCheck != null &&
        now.difference(lastCheck!) < const Duration(hours: 6)) {
      return;
    }
    if (!manual && ModalRoute.of(context)?.isCurrent != true) return;
    checking = true;
    if (manual) toast(context, 'Memeriksa pembaruan…');
    try {
      final app = (await _channel.invokeMapMethod<String, dynamic>(
        'installed',
      ))!;
      if (!mounted) return;
      installed = app['version'] as String;
      final release = await widget.readRelease();
      if (!mounted) return;
      if (!release.newerThan(app['code'] as int)) {
        lastCheck = now;
        if (manual) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          toast(context, 'Versi $installed sudah terbaru.');
        }
        return;
      }
      if (!manual && ModalRoute.of(context)?.isCurrent != true) return;
      lastCheck = now;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _UpdateDialog(release, installed),
      );
    } catch (_) {
      if (manual && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Versi belum bisa diperiksa'),
            content: Text(
              '${installed.isEmpty ? '' : 'Versi terpasang $installed. '}Periksa koneksi internet atau buka halaman unduhan resmi.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  openWeb(context, _downloadPage);
                },
                child: const Text('Buka unduhan'),
              ),
            ],
          ),
        );
      }
    } finally {
      checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class UpdateButton extends StatelessWidget {
  const UpdateButton({super.key});
  @override
  Widget build(BuildContext context) {
    final gate = context.findAncestorStateOfType<_UpdateGateState>();
    if (gate == null || !gate.enabled) return const SizedBox.shrink();
    void run() => gate.check(manual: true);
    return TextButton.icon(
      onPressed: run,
      icon: const Icon(Icons.system_update_outlined, size: 18),
      label: const Text('Cek pembaruan'),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog(this.release, this.installed);
  final AndroidRelease release;
  final String installed;
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool busy = false;
  String? error;
  Future<void> update() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final release = widget.release;
    try {
      await _channel.invokeMethod<void>('update', {
        'version': release.version,
        'code': release.code,
        'sha256': release.sha256,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = e is PlatformException && e.code == 'permission'
            ? 'Izin pemasangan belum diberikan. Anda bisa mengunduh lewat browser.'
            : 'Paket belum dapat diunduh, diverifikasi, atau dibuka. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      icon: const Icon(Icons.system_update_outlined),
      title: const Text('Pembaruan tersedia'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Versi ${widget.installed} → ${widget.release.version}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 10),
            const Text('Mengunduh dan memeriksa APK. Tetap buka aplikasi ini.'),
          ] else ...[
            const Text(
              'Simpan pekerjaan Anda. Setelah unduhan selesai, izinkan pemasangan jika Android meminta, lalu pilih Perbarui.',
            ),
            if (error != null) ...[const SizedBox(height: 12), Text(error!)],
          ],
        ],
      ),
      actions: busy
          ? []
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Nanti'),
              ),
              if (error != null)
                TextButton(
                  onPressed: () => openWeb(context, _downloadPage),
                  child: const Text('Buka unduhan'),
                ),
              FilledButton(
                onPressed: update,
                child: Text(error == null ? 'Perbarui' : 'Coba lagi'),
              ),
            ],
    ),
  );
}
