import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

Future<String Function(String)> loadRustCore() async {
  final libraryName = Platform.isWindows
      ? 'bank_sampah_core.dll'
      : Platform.isMacOS
      ? 'libbank_sampah_core.dylib'
      : 'libbank_sampah_core.so';
  final windowsLibrary = File(Platform.resolvedExecutable).parent.uri
      .resolve(libraryName)
      .toFilePath();
  final path = Platform.isAndroid
      ? libraryName
      : Platform.environment['BANK_CORE_LIBRARY'] ??
            (Platform.isWindows && File(windowsLibrary).existsSync()
                ? windowsLibrary
                : '${Directory.current.path}/build/rust/$libraryName');
  final library = DynamicLibrary.open(path);
  final allocate = library
      .lookupFunction<
        Pointer<Uint8> Function(Uint32),
        Pointer<Uint8> Function(int)
      >('bank_core_alloc');
  final execute = library
      .lookupFunction<
        Pointer<Uint8> Function(Pointer<Uint8>),
        Pointer<Uint8> Function(Pointer<Uint8>)
      >('bank_core_run');
  final free = library
      .lookupFunction<
        Void Function(Pointer<Uint8>),
        void Function(Pointer<Uint8>)
      >('bank_core_free');

  return (request) {
    final bytes = utf8.encode(request);
    final input = allocate(bytes.length);
    if (input == nullptr) throw StateError('Permintaan Rust terlalu besar.');
    try {
      (input + 4).asTypedList(bytes.length).setAll(0, bytes);
      final output = execute(input);
      if (output == nullptr) throw StateError('Modul Rust menolak permintaan.');
      try {
        final length = ByteData.sublistView(output.asTypedList(4))
            .getUint32(0, Endian.little);
        return utf8.decode((output + 4).asTypedList(length));
      } finally {
        free(output);
      }
    } finally {
      free(input);
    }
  };
}
