import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

class SvgAssetNotificationImageDataSource {
  Future<Uint8List?> toPngBytes({
    required String assetPath,
    int size = 256,
  }) async {
    try {
      final pictureInfo = await vg.loadPicture(
        SvgAssetLoader(assetPath),
        null,
      );
      try {
        final image = await pictureInfo.picture.toImage(size, size);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          return bytes?.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      } finally {
        pictureInfo.picture.dispose();
      }
    } catch (_) {
      return null;
    }
  }
}
