import 'dart:io';
import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

@lazySingleton
class KhatamArchiveFileService {
  Future<ShareResult> shareCsv(List<int> bytes) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/qurafy-khatam-archive.csv');
    await file.writeAsBytes(Uint8List.fromList(bytes), flush: true);

    try {
      return await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          title: 'Arsip Khatam Qurafy',
        ),
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<ShareResult> shareSummary(String text) {
    return SharePlus.instance.share(
      ShareParams(text: text, title: 'Perjalanan Khatam'),
    );
  }
}
