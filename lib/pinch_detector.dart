import 'package:flutter/widgets.dart';

/// 2 本の指の間が、はじめと比べてどれだけ広がったか（1 より大きいと広げた）。
/// ここで「広げた」「つまんだ」を決める。
enum Pinch { open, close }

/// 指の間の長さの比から、広げたか・つまんだかを決める（どちらでもなければ null）。
Pinch? pinchOf(double startDistance, double distance) {
  if (startDistance <= 0) return null;
  final ratio = distance / startDistance;
  if (ratio >= 1.35) return Pinch.open;
  if (ratio <= 0.75) return Pinch.close;
  return null;
}

/// ピンチアウト・ピンチインを見つける。
///
/// 指の動きを横取りしないので、中の左右・上下のスワイプはそのまま使える。
/// 1 回のピンチで [onPinch] を呼ぶのは 1 度だけ。
/// [onZoom] は指が動くたびに、指の間の比と、指の真ん中の位置（0〜1 の割合）を知らせる。
/// 指を離すと [onZoomEnd] を呼ぶ。
class PinchDetector extends StatefulWidget {
  const PinchDetector({
    super.key,
    required this.onPinch,
    required this.child,
    this.onZoom,
    this.onZoomEnd,
  });

  final ValueChanged<Pinch> onPinch;
  final void Function(double ratio, Offset focal)? onZoom;
  final VoidCallback? onZoomEnd;
  final Widget child;

  @override
  State<PinchDetector> createState() => _PinchDetectorState();
}

class _PinchDetectorState extends State<PinchDetector> {
  final Map<int, Offset> _points = {};
  double? _startDistance;
  bool _fired = false;

  double get _distance {
    final p = _points.values.take(2).toList();
    return (p[0] - p[1]).distance;
  }

  void _down(PointerDownEvent e) {
    _points[e.pointer] = e.localPosition;
    if (_points.length == 2) {
      _startDistance = _distance;
      _fired = false;
    }
  }

  void _move(PointerMoveEvent e) {
    if (!_points.containsKey(e.pointer)) return;
    _points[e.pointer] = e.localPosition;
    final start = _startDistance;
    if (_points.length != 2 || start == null || start <= 0) return;
    final size = context.size;
    if (widget.onZoom != null && size != null && !size.isEmpty) {
      final p = _points.values.take(2).toList();
      final mid = (p[0] + p[1]) / 2;
      widget.onZoom!(
        _distance / start,
        Offset(
          (mid.dx / size.width).clamp(0.0, 1.0),
          (mid.dy / size.height).clamp(0.0, 1.0),
        ),
      );
    }
    if (_fired) return;
    final pinch = pinchOf(start, _distance);
    if (pinch != null) {
      _fired = true;
      widget.onPinch(pinch);
    }
  }

  void _up(PointerEvent e) {
    _points.remove(e.pointer);
    if (_points.length < 2 && _startDistance != null) {
      _startDistance = null;
      widget.onZoomEnd?.call();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.child,
  );
}
