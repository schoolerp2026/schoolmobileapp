import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class PickedMaterialFile {
  const PickedMaterialFile({
    required this.name,
    this.path,
    this.bytes,
    this.size = 0,
  });

  final String name;
  final String? path;
  final Uint8List? bytes;
  final int size;
}

/// Testable wrapper over `file_picker` and `url_launcher` for Teaching Materials.
class MaterialFileService {
  static const _allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
  ];

  Future<List<PickedMaterialFile>> pickFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExtensions,
    );
    final result = <PickedMaterialFile>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      result.add(
        PickedMaterialFile(
          name: file.name,
          path: file.path,
          bytes: bytes,
          size: file.lengthSync() ?? bytes.length,
        ),
      );
    }
    return result;
  }

  Future<bool> openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
