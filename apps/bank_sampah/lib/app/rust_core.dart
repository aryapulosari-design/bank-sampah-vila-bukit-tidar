import 'dart:convert';

import 'rust_core_native.dart'
    if (dart.library.js_interop) 'rust_core_web.dart'
    as platform;

late final String Function(String) _run;

Future<void> initializeRustCore() async {
  _run = await platform.loadRustCore();
}

T rustCore<T>(String operation, Map<String, Object?> arguments) {
  final reply = _run(jsonEncode({'op': operation, ...arguments}));
  return jsonDecode(reply) as T;
}
