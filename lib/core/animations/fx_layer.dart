import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

enum FxKind { flour, crumb, shred, steam, sparkle, coin }

class _Bit {
  double x = 0, y = 0, vx = 0, vy = 0, life = 0, span = 1, size = 1, spin = 0;
  Color color = const Color(0xFFFFFFFF);
  FxKind kind = FxKind.crumb;
}

/// A fixed pool of particles shared by the whole kitchen.
class FxController extends ChangeNotifier {
  static const _max = 160;
  final List<_Bit> _bits = [];
  final List<_Bit> _free = [for (var i = 0; i < _max; i++) _Bit()];
  final _rnd = math.Random();
  final layerKey = GlobalKey();

  bool get active => _bits.isNotEmpty;
  VoidCallback? onWake;

  /// Emits at [local] within [context]'s render box.
  void at(BuildContext context, Offset local, FxKind kind, {int count = 8, Color color = const Color(0xFFFFF4DC)}) {
    final box = context.findRenderObject(), layer = layerKey.currentContext?.findRenderObject();
    if (box is! RenderBox || layer is! RenderBox || !box.attached || !box.hasSize) return;
    emit(layer.globalToLocal(box.localToGlobal(local)), kind, count: count, color: color);
  }

  void emit(Offset p, FxKind kind, {int count = 8, Color color = const Color(0xFFFFF4DC)}) {
    for (var i = 0; i < count && _free.isNotEmpty; i++) {
      final b = _free.removeLast(), a = _rnd.nextDouble() * 2 * math.pi;
      final speed = switch (kind) {
        FxKind.flour => 90.0,
        FxKind.steam => 24.0,
        FxKind.shred => 70.0,
        FxKind.coin => 320.0,
        _ => 210.0,
      };
      b
        ..x = p.dx + _rnd.nextDouble() * 20 - 10
        ..y = p.dy + _rnd.nextDouble() * 20 - 10
        ..vx = math.cos(a) * speed * (.4 + _rnd.nextDouble() * .6)
        ..vy =
            math.sin(a) * speed * (.4 + _rnd.nextDouble() * .6) -
            (kind == FxKind.coin
                ? 420
                : kind == FxKind.crumb
                ? 120
                : 0)
        ..life = 0
        ..span =
            switch (kind) {
              FxKind.steam => 1.3,
              FxKind.coin => .9,
              FxKind.flour => .8,
              _ => .55,
            } *
            (.7 + _rnd.nextDouble() * .6)
        ..size =
            switch (kind) {
              FxKind.flour => 16,
              FxKind.steam => 22,
              FxKind.coin => 24,
              FxKind.sparkle => 15,
              _ => 9,
            } *
            (.6 + _rnd.nextDouble() * .7)
        ..spin = a
        ..color = color
        ..kind = kind;
      _bits.add(b);
    }
    onWake?.call();
  }

  void step(double dt) {
    for (var i = _bits.length - 1; i >= 0; i--) {
      final b = _bits[i]..life += dt;
      if (b.life >= b.span) {
        _bits.removeAt(i);
        _free.add(b);
        continue;
      }
      b
        ..vy +=
            switch (b.kind) {
              FxKind.steam => -60,
              FxKind.flour => 10,
              FxKind.sparkle => 60,
              _ => 900,
            } *
            dt
        ..x += b.vx * dt
        ..y += b.vy * dt
        ..spin += dt * 5;
      if (b.kind == FxKind.flour) b.vx *= .95;
    }
    notifyListeners();
  }
}

class FxScope extends InheritedWidget {
  const FxScope({super.key, required this.fx, required super.child});
  final FxController fx;
  static FxController? of(BuildContext c) => c.getInheritedWidgetOfExactType<FxScope>()?.fx;
  @override
  bool updateShouldNotify(FxScope old) => old.fx != fx;
}

class FxLayer extends StatefulWidget {
  const FxLayer(this.fx, {super.key});
  final FxController fx;
  @override
  State<FxLayer> createState() => _FxLayerState();
}

class _FxLayerState extends State<FxLayer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    widget.fx.onWake = () {
      if (mounted && !_ticker.isActive) {
        _last = Duration.zero;
        _ticker.start();
      }
    };
  }

  void _tick(Duration now) {
    widget.fx.step(math.min((now - _last).inMicroseconds / 1e6, .05));
    _last = now;
    if (!widget.fx.active) _ticker.stop();
  }

  @override
  void dispose() {
    widget.fx.onWake = null;
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(key: widget.fx.layerKey, size: Size.infinite, painter: _FxPainter(widget.fx)),
    ),
  );
}

class _FxPainter extends CustomPainter {
  _FxPainter(this.fx) : super(repaint: fx);
  final FxController fx;
  final _p = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in fx._bits) {
      final t = b.life / b.span, a = (1 - t) * (b.kind == FxKind.steam || b.kind == FxKind.flour ? .55 : 1);
      _p
        ..style = PaintingStyle.fill
        ..color = b.color.withValues(alpha: a);
      final c = Offset(b.x, b.y);
      switch (b.kind) {
        case FxKind.flour || FxKind.steam:
          canvas.drawCircle(c, b.size * (1 + t * 1.6), _p);
        case FxKind.shred:
          _p
            ..strokeWidth = b.size * .6
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(c, c + Offset(math.cos(b.spin), math.sin(b.spin)) * b.size * 2, _p);
        case FxKind.crumb:
          canvas.drawOval(Rect.fromCenter(center: c, width: b.size * 1.5, height: b.size), _p);
        case FxKind.coin:
          final w = b.size * (math.cos(b.spin).abs() * .8 + .2);
          canvas.drawOval(Rect.fromCenter(center: c, width: w * 2, height: b.size * 2), _p);
          canvas.drawOval(
            Rect.fromCenter(center: c, width: w * 2, height: b.size * 2),
            _p
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = const Color(0xFF4B352A).withValues(alpha: a),
          );
        case FxKind.sparkle:
          final path = Path();
          for (var i = 0; i < 8; i++) {
            final r = i.isEven ? b.size : b.size * .35, an = b.spin * .3 + i * math.pi / 4, o = c + Offset(math.cos(an), math.sin(an)) * r;
            i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
          }
          canvas.drawPath(path..close(), _p);
      }
    }
  }

  @override
  bool shouldRepaint(_FxPainter old) => false;
}
