import 'package:flutter/material.dart';

/// Drives [MushafZoom] from outside (the reader's zoom buttons).
class MushafZoomController extends ChangeNotifier {
  _MushafZoomState? _state;

  void _attach(_MushafZoomState state) {
    // Called from the page's initState, i.e. during build: listeners must not
    // be notified here.
    _state = state;
  }

  void _detach(_MushafZoomState state) {
    if (_state == state) _state = null;
  }

  void _notify() => notifyListeners();

  double get scale => _state?.scale ?? 1.0;

  bool get zoomed => scale > 1.01;

  void zoomIn() => _state?.zoomBy(1.5);

  void zoomOut() => _state?.zoomBy(1 / 1.5);

  void reset() => _state?.resetZoom();
}

/// Pinch-to-zoom and pan for one mushaf page.
///
/// It listens to raw pointer events instead of joining the gesture arena, so
/// the surrounding [PageView] keeps its normal one-finger swipe while the page
/// is at 1x. Once the page is zoomed (or two fingers are down) the reader locks
/// page turning and one finger pans the zoomed page instead.
class MushafZoom extends StatefulWidget {
  final Widget child;
  final MushafZoomController? controller;

  /// Called with true while the page is zoomed or a pinch is in progress, so
  /// the reader can stop turning pages under the fingers.
  final ValueChanged<bool>? onZoomChanged;

  final double minScale;
  final double maxScale;

  const MushafZoom({
    super.key,
    required this.child,
    this.controller,
    this.onZoomChanged,
    this.minScale = 1.0,
    this.maxScale = 4.0,
  });

  @override
  State<MushafZoom> createState() => _MushafZoomState();
}

class _MushafZoomState extends State<MushafZoom> {
  double _scale = 1.0;

  /// Translation in viewport pixels, applied after scaling about the centre.
  Offset _offset = Offset.zero;

  Size _size = Size.zero;
  bool _reported = false;
  double _reportedScale = 1.0;

  final Map<int, Offset> _pointers = {};
  double _startSpan = 0;
  Offset _startFocal = Offset.zero;
  double _startScale = 1.0;
  Offset _startOffset = Offset.zero;
  Offset? _lastSingle;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
  }

  @override
  void didUpdateWidget(covariant MushafZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    super.dispose();
  }

  double get scale => _scale;

  bool get _zoomed => _scale > 1.01;

  bool get _pinching => _pointers.length > 1;

  void _notifyZoomState() {
    final locked = _zoomed || _pinching;
    if (locked != _reported) {
      _reported = locked;
      widget.onZoomChanged?.call(locked);
    }
    if (_scale != _reportedScale) {
      _reportedScale = _scale;
      widget.controller?._notify();
    }
  }

  Offset get _center => Offset(_size.width / 2, _size.height / 2);

  void _clampOffset() {
    if (_scale <= 1.01) {
      _offset = Offset.zero;
      return;
    }
    final maxX = (_scale - 1) * _size.width / 2;
    final maxY = (_scale - 1) * _size.height / 2;
    _offset = Offset(
      _offset.dx.clamp(-maxX, maxX),
      _offset.dy.clamp(-maxY, maxY),
    );
  }

  void zoomBy(double factor) {
    final next = (_scale * factor).clamp(widget.minScale, widget.maxScale);
    if ((next - _scale).abs() < 0.001) return;
    setState(() {
      _scale = next;
      _clampOffset();
    });
    _notifyZoomState();
  }

  void resetZoom() {
    if (_scale == 1.0 && _offset == Offset.zero) return;
    setState(() {
      _scale = 1.0;
      _offset = Offset.zero;
    });
    _notifyZoomState();
  }

  void _beginPinch() {
    final points = _pointers.values.toList();
    if (points.length < 2) return;
    _startSpan = (points[0] - points[1]).distance;
    _startFocal = (points[0] + points[1]) / 2 - _center;
    _startScale = _scale;
    _startOffset = _offset;
    _lastSingle = null;
  }

  void _updatePinch() {
    if (_startSpan <= 0) return;
    final points = _pointers.values.toList();
    if (points.length < 2) return;
    final span = (points[0] - points[1]).distance;
    if (span <= 0) return;
    final focal = (points[0] + points[1]) / 2 - _center;

    final nextScale = (_startScale * (span / _startSpan))
        .clamp(widget.minScale, widget.maxScale);

    // Keep the point that was under the fingers at the start of the pinch
    // under the fingers now: screen = center + offset + scale * q.
    final anchor = (_startFocal - _startOffset) / _startScale;
    setState(() {
      _scale = nextScale;
      _offset = focal - anchor * nextScale;
      _clampOffset();
    });
    _notifyZoomState();
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2) {
      _beginPinch();
    } else if (_pointers.length == 1) {
      _lastSingle = _zoomed ? event.localPosition : null;
    }
    _notifyZoomState();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length > 1) {
      _updatePinch();
      return;
    }
    if (!_zoomed || _lastSingle == null) return;
    final delta = event.localPosition - _lastSingle!;
    _lastSingle = event.localPosition;
    setState(() {
      _offset += delta;
      _clampOffset();
    });
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) {
      _startSpan = 0;
    }
    if (_pointers.length == 1) {
      _lastSingle = _zoomed ? _pointers.values.first : null;
    } else if (_pointers.isEmpty) {
      _lastSingle = null;
    }
    _notifyZoomState();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return ClipRect(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerEnd,
            onPointerCancel: _onPointerEnd,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
                ..scaleByDouble(_scale, _scale, 1, 1),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
