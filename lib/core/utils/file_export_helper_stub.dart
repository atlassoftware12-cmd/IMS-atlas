import 'dart:typed_data';

Future<String> saveBinaryFile({
  required Uint8List bytes,
  required String filename,
  String mimeType = 'application/pdf',
}) {
  throw UnsupportedError('saveBinaryFile is not supported on this platform.');
}
