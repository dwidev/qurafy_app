import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/share_card_data.dart';

/// Mengubah kartu bagikan yang sedang tampil menjadi PNG, lalu menyimpannya
/// ke Galeri atau membukanya lewat system share sheet.
///
/// Render memakai batas gambar di layar, jadi hasil ekspor sama persis dengan
/// pratinjau — termasuk pilihan sudut di alat "Sudut".
@lazySingleton
class ShareCardImageService {
  /// Sisi pendek PNG hasil ekspor. Rasio kartu menentukan sisi lainnya.
  static const double _exportWidth = 1080.0;

  /// Menunggu satu bingkai supaya lapisan kartu tidak sedang menunggu paint
  /// saat gambarnya dibaca.
  Future<Uint8List> capture(GlobalKey cardKey) async {
    await WidgetsBinding.instance.endOfFrame;
    final renderObject = cardKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary ||
        renderObject.size.width <= 0.0) {
      throw StateError('Kartu belum siap dirender');
    }

    final image = await renderObject.toImage(
      pixelRatio: _exportWidth / renderObject.size.width,
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Gambar kartu kosong');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Melempar `GalException` bila izin ditolak atau penyimpanan bermasalah;
  /// pemanggil yang menerjemahkannya jadi pesan.
  Future<void> saveToGallery(Uint8List bytes, {required String name}) =>
      Gal.putImageBytes(bytes, name: name);

  Future<ShareResult> share(
    Uint8List bytes, {
    required String name,
    String? text,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name.png');
    await file.writeAsBytes(bytes, flush: true);

    try {
      return await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: text,
        ),
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  /// Nama file dari label sumber, mis. `qurafy-qs-al-baqarah-2-255`.
  String fileName(ShareCardData data) {
    final slug = data.sourceLabel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'qurafy-kartu' : 'qurafy-$slug';
  }
}
