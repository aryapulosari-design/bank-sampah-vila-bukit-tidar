import 'dart:async';
import 'dart:io';

// Only accept one local PKCE response. Supabase verifies it against the
// verifier saved by the SDK on this device.
class AuthCallback {
  HttpServer? _server;
  Timer? _expiry;

  Future<String?> listen(Future<void> Function(String) exchange) async {
    if (!Platform.isWindows) return null;
    close();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 3000);
    _server = server;
    _expiry = Timer(const Duration(minutes: 10), close);
    server.listen((request) async {
      final response = request.response;
      final uri = request.uri;
      final code = uri.queryParameters['code'];
      if (request.method != 'GET' ||
          request.headers.value('host') != 'localhost:3000' ||
          uri.path != '/' ||
          (code == null && !uri.queryParameters.containsKey('error'))) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      close();
      var ok = false;
      if (code != null && code.isNotEmpty) {
        try {
          await exchange(code);
          ok = true;
        } catch (_) {
          // Never echo a callback code or provider error into the browser.
        }
      }
      response.headers
        ..contentType = ContentType.html
        ..set('Cache-Control', 'no-store')
        ..set('Referrer-Policy', 'no-referrer')
        ..set(
          'Content-Security-Policy',
          "default-src 'none'; style-src 'unsafe-inline'",
        );
      final message = ok
          ? 'Berhasil masuk. Kembali ke aplikasi Bank Sampah di Windows.'
          : 'Sesi belum tersambung. Kembali ke aplikasi dan coba masuk lagi.';
      response.write(
        '<!doctype html><html lang="id"><meta charset="utf-8">'
        '<title>Bank Sampah RW 11</title>'
        '<body style="font:18px system-ui;max-width:560px;margin:12vh auto;padding:24px;color:#004858">'
        '<h1>Bank Sampah RW 11</h1><p>$message</p>Tab ini bisa ditutup.</body></html>',
      );
      await response.close();
    }, onError: (Object _) => close());
    return 'http://localhost:3000/';
  }

  void close() {
    _expiry?.cancel();
    unawaited(_server?.close());
    _server = null;
  }
}
