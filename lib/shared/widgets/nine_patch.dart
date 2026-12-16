import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Stretches a panel picture while keeping its hand-drawn borders intact at any size.
class NinePatch extends StatefulWidget {
  const NinePatch({super.key, required this.asset, required this.slice, this.scale = 1, this.opacity = 1, this.filter, this.child});

  final String asset;

  /// The stretchable middle, in picture pixels.
  final Rect slice;

  /// Picture pixels per stage pixel; larger gives finer borders.
  final double scale;
  final double opacity;
  final ColorFilter? filter;
  final Widget? child;

  @override
  State<NinePatch> createState() => _NinePatchState();
}

class _NinePatchState extends State<NinePatch> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final _listener = ImageStreamListener((info, _) {
    if (!mounted) return info.dispose();
    setState(() {
      _info?.dispose();
      _info = info;
    });
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(NinePatch old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) _resolve();
  }

  void _resolve() {
    final s = AssetImage(widget.asset).resolve(createLocalImageConfiguration(context));
    if (s.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = s..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _NinePatchPainter(_info?.image, widget.slice, widget.scale, widget.opacity, widget.filter), child: widget.child);
}

class _NinePatchPainter extends CustomPainter {
  const _NinePatchPainter(this.image, this.slice, this.scale, this.opacity, this.filter);
  final ui.Image? image;
  final Rect slice;
  final double scale;
  final double opacity;
  final ColorFilter? filter;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img == null || size.isEmpty) return;
    final bordersW = img.width - slice.width, bordersH = img.height - slice.height;
    // Shrink the borders rather than letting them overlap in a small box.
    final k = math.min(1 / scale, math.min(size.width / (bordersW + 2), size.height / (bordersH + 2)));
    canvas
      ..save()
      ..scale(k)
      ..drawImageNine(
        img,
        slice,
        Offset.zero & (size / k),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = filter
          ..color = Color.fromRGBO(0, 0, 0, opacity),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_NinePatchPainter o) => o.image != image || o.slice != slice || o.scale != scale || o.opacity != opacity || o.filter != filter;
}
