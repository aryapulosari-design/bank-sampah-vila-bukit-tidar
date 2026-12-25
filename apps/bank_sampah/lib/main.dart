import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor, Clipboard, ClipboardData;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/data.dart';
import 'app/demo.dart';
import 'app/cloud_practice.dart';
import 'app/rust_core.dart';
import 'app/shell.dart';
import 'app/theme.dart';
import 'app/updates.dart';
import 'shared/panduan_peran.dart';
import 'features/setoran/setoran.dart';
import 'shared/forms.dart';
import 'shared/jenis_rekap.dart';
import 'shared/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  final uri = Uri.tryParse(url);
  final reachesBackend =
      uri != null &&
      uri.host.isNotEmpty &&
      (uri.scheme == 'https' ||
          (appEnvironment == 'staging' &&
              uri.scheme == 'http' &&
              const ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host)));
  final valid =
      appEnvironment == 'demo' ||
      (const ['staging', 'production'].contains(appEnvironment) &&
          reachesBackend &&
          key.startsWith('sb_publishable_'));
  if (!valid || (appFlavor != null && appFlavor != appEnvironment)) {
    startupError('Konfigurasi lingkungan Bank Sampah belum lengkap.');
    return;
  }
  try {
    await initializeRustCore();
  } catch (error) {
    debugPrint('Modul Rust gagal dimuat: $error');
    startupError('Modul Bank Sampah belum bisa dimuat. Buka ulang aplikasi.');
    return;
  }
  final BankStore store;
  if (appEnvironment == 'demo') {
    store = DemoStore();
  } else {
    await Supabase.initialize(url: url, publishableKey: key);
    store = SupabaseStore(Supabase.instance.client);
  }
  runApp(
    ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const BankApp(),
    ),
  );
}

void startupError(String message) => runApp(
  MaterialApp(
    theme: bankTheme(),
    home: Scaffold(
      body: Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(message)),
      ),
    ),
  ),
);

class BankApp extends StatelessWidget {
  const BankApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Bank Sampah Klasik',
    debugShowCheckedModeBanner: false,
    theme: bankTheme(),
    locale: const Locale('id', 'ID'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('id', 'ID')],
    home: const UpdateGate(child: AccessGate()),
  );
}

class AccessGate extends ConsumerStatefulWidget {
  const AccessGate({super.key});
  @override
  ConsumerState<AccessGate> createState() => _AccessGateState();
}

class _AccessGateState extends ConsumerState<AccessGate> {
  final email = TextEditingController(), password = TextEditingController();
  final confirm = TextEditingController();
  final form = GlobalKey<FormState>();
  bool registering = false;
  Future<bool>? googleStatus;
  Timer? resendTimer;
  int resendWait = 0;
  final top = ScrollController();
  String? notice;
  late final StreamSubscription<void> subscription;
  StreamSubscription<void>? googleSubscription;
  Data? profile;
  String? error;
  bool busy = true, hidePassword = true, consumedLink = false;
  BankStore get store => ref.read(storeProvider);

  @override
  void initState() {
    super.initState();
    subscription = store.signedOut.listen((_) {
      if (!mounted) return;
      final previous = profile;
      if (previous != null) {
        unawaited(clearDraft(str(previous['id'])).catchError((Object _) {}));
      }
      setState(() {
        profile = null;
        error = null;
      });
      ref.invalidate(readProvider);
    }, onError: (_) {});
    if (!store.demo) {
      googleSubscription = store.signedIn.listen(
        (_) {
          if (mounted && !busy && profile == null) {
            authenticate(store.restore);
          }
        },
        onError: (Object e) {
          if (mounted && profile == null) {
            setState(() {
              notice = null;
              error = 'Tautan belum bisa membuka sesi. Coba masuk dengan email dan kata sandi. Jika email belum terkonfirmasi, minta tautan baru.';
            });
            showFeedback();
          }
        },
      );
    }
    authenticate(store.restore);
  }

  void showFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && top.hasClients) top.jumpTo(0);
    });
  }

  void startCooldown() {
    resendTimer?.cancel();
    resendWait = 60;
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || resendWait <= 1) timer.cancel();
      if (mounted) setState(() => resendWait--);
    });
  }

  bool validEmail(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '');

  Future<void> resend() async {
    final address = email.text.trim();
    if (!validEmail(address)) {
      setState(() {
        error = 'Isi alamat email yang dipakai saat mendaftar.';
        notice = null;
      });
      showFeedback();
      return;
    }
    if (busy || resendWait > 0) return;
    setState(() {
      busy = true;
      notice = error = null;
    });
    try {
      await store.resendConfirmation(address);
      if (!mounted) return;
      startCooldown();
      notice =
          'Jika akun belum dikonfirmasi, cek email di $address. Buka tautan terbaru di HP ini, lalu masuk dengan kata sandi.';
    } catch (e) {
      if (mounted) error = errorMessage(e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        showFeedback();
      }
    }
  }

  Future<void> confirmPracticeReset(CloudPractice practice) async {
    if (busy) return;
    final reset = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialog) => AlertDialog(
        title: const Text('Atur ulang latihan?'),
        content: Text(
          practice.guestCode != null
              ? 'Perubahan ketiga peran di ruang demo ini akan diganti dengan data awal untuk semua peserta yang memakai kode yang sama. Buku RW tetap utuh.'
              : 'Semua perubahan latihan untuk ketiga peran di akun ini akan dihapus dari Supabase dan diganti dengan data awal. Perangkat lain akan melihatnya saat membuka ulang latihan. Buku RW dan akun login tetap utuh.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Ya, atur ulang'),
          ),
        ],
      ),
    );
    if (!mounted || reset != true) return;
    setState(() {
      busy = true;
      notice = error = null;
    });
    try {
      await practice.resetPractice();
      if (!mounted) return;
      ref.invalidate(readProvider);
      ref.invalidate(previewProvider);
      notice = 'Latihan kembali ke data awal. Buku RW tetap utuh.';
    } catch (e) {
      error =
          'Atur ulang belum terkonfirmasi. Buka kembali latihan. ${errorMessage(e)}';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        showFeedback();
      }
    }
  }

  Future<void> openGuest({bool join = false}) async {
    if (busy) return;
    String? invite;
    if (join) {
      var code = '';
      final key = GlobalKey<FormState>();
      invite = await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Gabung demo'),
          content: Form(
            key: key,
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'Kode demo',
                hintText: 'Tempel kode dari teman',
              ),
              autofocus: true,
              onChanged: (value) => code = value.trim().toLowerCase(),
              validator: (_) =>
                  RegExp(
                    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
                  ).hasMatch(code)
                  ? null
                  : 'Periksa kode dari pembuat demo.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(dialog, code);
              },
              child: const Text('Gabung'),
            ),
          ],
        ),
      );
      if (!mounted || invite == null) return;
    }
    password.clear();
    confirm.clear();
    setState(() {
      busy = true;
      error = notice = null;
    });
    final CloudPractice practice;
    try {
      practice = await ref.read(guestFactoryProvider)(invite);
      await practice.open();
    } catch (e) {
      if (mounted) {
        error = 'Demo belum terbuka. ${errorMessage(e)}';
        showFeedback();
      }
      return;
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _PracticeSession(practice)),
      );
    }
  }

  Future<void> openPractice() async {
    if (busy) return;
    if (store.accountEmail == null) {
      if (form.currentState?.validate() != true) {
        setState(
          () => error =
              'Isi email dan kata sandi untuk masuk ke latihan Supabase.',
        );
        showFeedback();
        return;
      }
      await authenticate(submit);
      if (!mounted || store.accountEmail == null) return;
    }
    final account = store.accountEmail;
    final CloudPractice practice;
    setState(() => busy = true);
    try {
      practice = ref.read(practiceFactoryProvider)();
      await practice.open();
    } catch (e) {
      if (mounted) {
        toast(context, 'Latihan Supabase gagal dibuka. ${errorMessage(e)}');
      }
      return;
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (!mounted || store.accountEmail != account) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _PracticeSession(practice)));
  }

  Future<void> authenticate(Future<Data?> Function() login) async {
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      final result = await login();
      if (!mounted) return;
      password.clear();
      confirm.clear();
      ref.invalidate(readProvider);
      setState(() => profile = result);
      final deepLink = kIsWeb && !consumedLink
          ? Uri.base.queryParameters['bukti']
          : null;
      if (result != null && deepLink != null && deepLink.isNotEmpty) {
        consumedLink = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            openReceipt(
              context,
              deepLink,
              canCorrect: result['peran'] == 'petugas',
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        if (store.accountEmail != null) {
          password.clear();
          confirm.clear();
        }
        setState(() => error = errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (notice != null || error != null) showFeedback();
      }
    }
  }

  void switchMode() {
    final address = email.text;
    form.currentState?.reset();
    email.text = address;
    password.clear();
    confirm.clear();
    setState(() {
      registering = !registering;
      hidePassword = true;
      error = notice = null;
    });
  }

  Future<Data?> submit() async {
    if (!registering) return store.signIn(email.text, password.text);
    final address = email.text.trim();
    final signedIn = await store.register(address, password.text);
    if (!mounted) return null;
    registering = false;
    hidePassword = true;
    if (signedIn) return store.restore();
    startCooldown();
    notice =
        'Cek kotak masuk dan spam di $address. Buka tautan terbaru di perangkat ini. Jika email sudah dikonfirmasi, langsung pilih Masuk. Tidak perlu daftar lagi.';
    return null;
  }

  Future<void> startGoogle() async {
    try {
      password.clear();
      confirm.clear();
      setState(() {
        error = notice = null;
        busy = true;
      });
      if (!await store.startGoogle()) {
        throw const BankError('Halaman masuk Google tidak bisa dibuka.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = errorMessage(e));
        showFeedback();
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (store.accountEmail != null) await authenticate(store.restore);
      }
    }
  }

  Future<void> signOut() async {
    final previous = profile;
    setState(() {
      registering = false;
      hidePassword = true;
      notice = null;
      profile = null;
      busy = true;
      error = null;
    });
    ref.invalidate(readProvider);
    try {
      await store.signOut(previous);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Keluar belum dikonfirmasi. Coba masuk untuk memeriksa sesi.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    resendTimer?.cancel();
    top.dispose();
    subscription.cancel();
    googleSubscription?.cancel();
    confirm.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = profile;
    if (active != null) {
      return BankShell(
        key: ValueKey(active['id']),
        profile: active,
        simulation: store.demo,
        practice: store.demo ? null : openPractice,
        signOut: signOut,
      );
    }
    final account = store.accountEmail;
    if (account != null) {
      return Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: Brand()),
                  const SizedBox(height: 32),
                  Text(
                    'Berhasil masuk',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  SelectableText(account),
                  const SizedBox(height: 16),
                  const Text(
                    'Akses data RW',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Setoran dan saldo hanya tersedia setelah pengurus menghubungkan akun ini dengan anggota RW. Jangan mendaftar ulang.',
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 20),
                  FeedbackLine(
                    busy ? 'Memeriksa akses RW…' : error ?? 'Akun belum terhubung dengan data RW. Hubungi pengurus.',
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : () => authenticate(store.restore),
                    child: const Text('Periksa akses'),
                  ),
                  TextButton(
                    onPressed: busy ? null : signOut,
                    child: const Text('Keluar'),
                  ),
                  const SizedBox(height: 12),
                  const JenisRekap(),
                  const PanduanPeran(),
                  const UpdateButton(),
                  const Divider(),
                  TextButton(
                    onPressed: busy ? null : openPractice,
                    child: const Text('Coba dengan akun latihan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final simulation = store.demo;
    final guest = store is CloudPractice
        ? (store as CloudPractice).guestCode
        : null;
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final login = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!wide) ...[
          const Align(alignment: Alignment.centerLeft, child: Brand()),
          const SizedBox(height: 20),
          const _WelcomePhoto(),
          const SizedBox(height: 24),
        ],
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              simulation
                  ? 'Pilih peran'
                  : registering
                  ? 'Daftar akun'
                  : 'Masuk ke akun Anda',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (simulation) const StatusPill('Simulasi', tone: 'menunggu'),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          guest != null
              ? 'Gunakan data fiktif. Ketiga peran terhubung selama 24 jam sejak simpan terakhir. Pilih Keluar untuk berganti peran.'
              : simulation
              ? store is CloudPractice
                    ? 'Latihan tersimpan di Supabase untuk akun ini. Keluar dari peran untuk berganti peran. Gunakan data fiktif.'
                    : 'Latihan lokal hilang saat ditutup. Masuk dengan email untuk menyimpan latihan di Supabase.'
              : registering
              ? 'Gunakan email aktif. Pengurus akan menghubungkan akun dengan data RW.'
              : 'Masuk untuk mengakses layanan Bank Sampah RW 11.',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 18),
        if (notice != null) ...[
          FeedbackLine(notice!),
          const SizedBox(height: 14),
        ],
        if (error != null) ...[
          FeedbackLine(error!, error: true),
          const SizedBox(height: 14),
        ],
        if (!simulation && !registering) ...[
          FilledButton.tonalIcon(
            onPressed: busy ? null : () => openGuest(),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Buka Demo'),
          ),
          const Text(
            'Tanpa login • 3 peran terhubung ke Supabase',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: muted),
          ),
          TextButton(
            onPressed: busy ? null : () => openGuest(join: true),
            child: const Text('Gabung dengan kode demo'),
          ),
          const Divider(),
          const SizedBox(height: 12),
        ],
        if (simulation && Navigator.of(context).canPop())
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali ke akun asli'),
          ),
        if (simulation)
          for (final (role, label, purpose, icon) in [
            (
              'warga',
              'Warga',
              'Cek jadwal dan bukti setoran',
              LucideIcons.userRound,
            ),
            (
              'petugas',
              'Petugas timbang',
              'Timbang dan catat setoran',
              LucideIcons.scale,
            ),
            (
              'bendahara',
              'Bendahara',
              'Kelola stok, penjualan, dan laporan',
              LucideIcons.layoutDashboard,
            ),
          ]) ...[
            Panel(
              padding: const EdgeInsets.all(3),
              child: EntryTile(
                icon: icon,
                title: label,
                subtitle: purpose,
                onTap: busy
                    ? null
                    : () => authenticate(() => store.signIn(role, '')),
              ),
            ),
            const SizedBox(height: 8),
          ],
        if (simulation) ...[
          if (guest != null) ...[
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: guest));
                if (context.mounted) {
                  toast(
                    context,
                    'Kode demo disalin. Bagikan hanya kepada peserta.',
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Salin kode demo'),
            ),
            const Text(
              'Siapa pun dengan kode ini dapat melihat, mengubah dan mengatur ulang demo bersama. Jangan bagikan ke publik.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ],
          if (store case final CloudPractice practice)
            TextButton.icon(
              onPressed: busy ? null : () => confirmPracticeReset(practice),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Atur ulang latihan'),
            ),
          const JenisRekap(),
        ] else
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field(
                  'Email',
                  email,
                  keyboard: TextInputType.emailAddress,
                  validate: (v) =>
                      validEmail(v) ? null : 'Masukkan alamat email.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: password,
                  obscureText: hidePassword,
                  validator: (value) => registering && (value?.length ?? 0) < 8
                      ? 'Gunakan minimal 8 karakter.'
                      : requiredText(value),
                  onFieldSubmitted: (_) {
                    if (!busy &&
                        !registering &&
                        form.currentState!.validate()) {
                      authenticate(submit);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Kata sandi',
                    suffixIcon: IconButton(
                      tooltip: hidePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(
                        hidePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                      ),
                      onPressed: () =>
                          setState(() => hidePassword = !hidePassword),
                    ),
                  ),
                ),
                if (registering) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirm,
                    obscureText: hidePassword,
                    decoration: const InputDecoration(
                      labelText: 'Ulangi kata sandi',
                    ),
                    validator: (value) => value != password.text
                        ? 'Kata sandi tidak sama.'
                        : requiredText(value),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () {
                          if (form.currentState!.validate()) {
                            authenticate(submit);
                          }
                        },
                  child: Text(
                    busy
                        ? 'Memproses…'
                        : registering
                        ? 'Buat akun'
                        : 'Masuk',
                  ),
                ),
                if (store.googleEnabled) ...[
                  const SizedBox(height: 10),
                  FutureBuilder<bool>(
                    future: googleStatus ??= store.googleAvailable(),
                    builder: (context, status) {
                      if (status.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      if (status.data == true) {
                        return OutlinedButton(
                          onPressed: busy ? null : startGoogle,
                          child: Text(
                            registering
                                ? 'Daftar dengan Google'
                                : 'Masuk dengan Google',
                          ),
                        );
                      }
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              status.hasError
                                  ? 'Status Google belum bisa diperiksa.'
                                  : 'Google belum aktif. Gunakan email.',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    googleStatus = store.googleAvailable();
                                  }),
                            child: const Text('Cek lagi'),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 6),
                TextButton(
                  onPressed: busy ? null : switchMode,
                  child: Text(
                    registering
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar',
                  ),
                ),
                if (!registering) ...[
                  TextButton(
                    onPressed: busy || resendWait > 0 ? null : resend,
                    child: Text(
                      resendWait == 0
                          ? 'Kirim ulang email konfirmasi'
                          : 'Kirim ulang dalam $resendWait detik',
                    ),
                  ),
                  const Divider(),
                  OutlinedButton.icon(
                    onPressed: busy ? null : openPractice,
                    icon: const Icon(LucideIcons.users, size: 18),
                    label: const Text('Masuk ke latihan Supabase'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Gunakan email dan kata sandi di atas. Ketiga peran berbagi satu ruang latihan pribadi, terpisah dari buku RW.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        if (!registering) const PanduanPeran(),
        if (!simulation) const UpdateButton(),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: () => openWeb(
            context,
            portalUrl.isEmpty ? 'https://rw11merjosari.org/' : portalUrl,
          ),
          icon: const Icon(LucideIcons.externalLink, size: 16),
          label: Text(
            portalUrl.isEmpty ? 'Situs RW XI Merjosari' : 'Buka portal warga',
          ),
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, size) {
            return Center(
              child: SingleChildScrollView(
                controller: top,
                padding: EdgeInsets.all(wide ? 36 : 18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 570,
                                padding: const EdgeInsets.all(34),
                                decoration: BoxDecoration(
                                  color: forestDark,
                                  borderRadius: BorderRadius.circular(19),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const Positioned(
                                      right: -105,
                                      top: -88,
                                      child: Orbit(size: 360),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Brand(inverse: true),
                                        const Spacer(),
                                        const IconTile(
                                          LucideIcons.leaf,
                                          background: Color(0xFF246343),
                                          color: leaf,
                                          size: 55,
                                        ),
                                        const SizedBox(height: 17),
                                        const Text(
                                          'Dari setoran\njadi dampak.',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 43,
                                            letterSpacing: -2,
                                            fontWeight: FontWeight.w800,
                                            height: 1.12,
                                          ),
                                        ),
                                        const SizedBox(height: 13),
                                        const Text(
                                          'Layanan Bank Sampah Vila Bukit Tidar untuk warga, petugas timbang, dan pengurus.',
                                          style: TextStyle(
                                            color: Color(0xFFC9E6D1),
                                            fontSize: 15,
                                            height: 1.65,
                                          ),
                                        ),
                                        const SizedBox(height: 22),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 38),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: login,
                              ),
                            ),
                          ],
                        )
                      : ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: login,
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Keep all practice routes and dialogs away from the operational RW store.
class _PracticeSession extends StatefulWidget {
  const _PracticeSession(this.practice);
  final CloudPractice practice;
  @override
  State<_PracticeSession> createState() => _PracticeSessionState();
}

class _PracticeSessionState extends State<_PracticeSession> {
  late final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(widget.practice)],
  );

  bool refreshing = false;
  Future<void> reloadDemo() async {
    if (refreshing) return;
    setState(() => refreshing = true);
    try {
      await widget.practice.open();
      if (!mounted) return;
      container.invalidate(readProvider);
      container.invalidate(previewProvider);
      toast(context, 'Data demo sudah diperbarui.');
    } catch (e) {
      if (mounted) toast(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  @override
  void dispose() {
    container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    container: container,
    child: NavigatorPopHandler<Object?>(
      onPopWithResult: (result) => navigation.currentState?.pop(result),
      child: Navigator(
        key: navigation,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Kembali ke akun asli',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                widget.practice.guestCode == null
                    ? 'Latihan • Supabase'
                    : 'Demo • Supabase',
              ),
              actions: [
                if (widget.practice.guestCode != null)
                  IconButton(
                    tooltip: 'Muat ulang demo',
                    onPressed: refreshing ? null : reloadDemo,
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
            body: const AccessGate(),
          ),
        ),
      ),
    ),
  );
  final navigation = GlobalKey<NavigatorState>();
}

class _WelcomePhoto extends StatelessWidget {
  const _WelcomePhoto();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: forestDark,
      image: const DecorationImage(
        image: AssetImage('assets/depo.webp'),
        fit: BoxFit.cover,
        alignment: Alignment.topRight,
      ),
    ),
    child: Container(
      constraints: const BoxConstraints(minHeight: 178),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.bottomLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF093621), Color(0xC00A3521), Color(0x000A3521)],
          stops: [0, .45, .84],
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'VILA BUKIT TIDAR',
            style: TextStyle(
              color: leaf,
              fontSize: 11,
              letterSpacing: 1.45,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Pilah dari rumah.\nSetor ke depo.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.16,
              letterSpacing: -.8,
            ),
          ),
        ],
      ),
    ),
  );
}

class Orbit extends StatelessWidget {
  const Orbit({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < 6; i++)
            Container(
              width: size - i * 31,
              height: size - i * 31,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF397A54)),
              ),
            ),
          Opacity(
            opacity: .35,
            child: Image.asset('assets/brand-inverse.png', width: size * .23),
          ),
        ],
      ),
    ),
  );
}
