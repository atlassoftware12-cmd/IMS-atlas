import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> saveBinaryFile({
  required Uint8List bytes,
  required String filename,
  String mimeType = 'application/pdf',
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final filePath = p.join(dir.path, filename);
  await File(filePath).writeAsBytes(bytes, flush: true);
  return filePath;
}
