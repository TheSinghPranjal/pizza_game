import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ingredients/domain/ingredient.dart';

/// Decoded topping pictures for the pizza painter. Holds only what the day needs.
class SpriteStore extends ChangeNotifier {
  final Map<String, ui.Image> _images = {};
  final Set<String> _asked = {};
  int version = 0;
  bool _gone = false;

  ui.Image? operator [](String? path) => path == null ? null : _images[path];

  Future<void> load(Iterable<Ingredient> ingredients) => Future.wait([
    for (final i in ingredients)
      for (final p in [i.preparedAsset, i.cookedAsset])
        if (p != null && _asked.add(p)) _one(p),
  ]);

  Future<void> _one(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    if (_gone) return image.dispose();
    _images[path] = image;
    version++;
    notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    for (final i in _images.values) {
      i.dispose();
    }
    super.dispose();
  }
}

final spritesProvider = ChangeNotifierProvider.autoDispose<SpriteStore>((_) => SpriteStore());
