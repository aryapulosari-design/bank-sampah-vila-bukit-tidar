import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('fetch')
external JSPromise<_Response> _fetch(String url);

@JS('WebAssembly.instantiate')
external JSPromise<_WasmModule> _instantiate(JSArrayBuffer bytes);

extension type _Response(JSObject _) implements JSObject {
  external bool get ok;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

extension type _WasmModule(JSObject _) implements JSObject {
  external _WasmInstance get instance;
}

extension type _WasmInstance(JSObject _) implements JSObject {
  external _WasmExports get exports;
}

extension type _WasmExports(JSObject _) implements JSObject {
  external _WasmMemory get memory;
  @JS('bank_core_alloc')
  external int allocate(int length);
  @JS('bank_core_run')
  external int execute(int address);
  @JS('bank_core_free')
  external void free(int address);
}

extension type _WasmMemory(JSObject _) implements JSObject {
  external JSArrayBuffer get buffer;
}

@JS('Uint8Array')
extension type _WasmBytes._(JSObject _) implements JSObject {
  external factory _WasmBytes(JSArrayBuffer buffer, int offset, int length);
  external void set(JSUint8Array bytes);
}

Future<String Function(String)> loadRustCore() async {
  final response = await _fetch('bank_sampah_core.wasm').toDart;
  if (!response.ok) throw StateError('Modul Rust tidak tersedia.');
  final wasm = await _instantiate(await response.arrayBuffer().toDart).toDart;
  final exports = wasm.instance.exports;

  return (request) {
    final bytes = utf8.encode(request);
    final input = exports.allocate(bytes.length);
    if (input == 0) throw StateError('Permintaan Rust terlalu besar.');
    try {
      _WasmBytes(
        exports.memory.buffer,
        input + 4,
        bytes.length,
      ).set(bytes.toJS);
      final output = exports.execute(input);
      if (output == 0) throw StateError('Modul Rust menolak permintaan.');
      try {
        final buffer = exports.memory.buffer;
        final header = JSUint8Array(buffer, output, 4).toDart;
        final length = ByteData.sublistView(header).getUint32(0, Endian.little);
        return utf8.decode(JSUint8Array(buffer, output + 4, length).toDart);
      } finally {
        exports.free(output);
      }
    } finally {
      exports.free(input);
    }
  };
}
