import 'dart:io';

import 'package:flutter/services.dart';

/// Flutter tests render text with the "Ahem" font, whose glyphs are full-width
/// squares, so layouts look ~2× wider than on a device. Loading the real
/// Roboto from the SDK makes layout tests meaningful. No-op if unavailable.
Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final loader = FontLoader('Roboto');
  for (final file in dir.listSync().whereType<File>()) {
    if (file.path.contains('Roboto-') && file.path.endsWith('.ttf')) {
      loader.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
    }
  }
  await loader.load();

  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await iconLoader.load();
  }
}
