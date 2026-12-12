import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A stack of cards: drag the top one away in any direction (it tilts and
/// flies off) and the next one rises from underneath. [rewind] brings the
/// last card back. Wraps around at the end.
class SwipeDeck<T> extends StatefulWidget {
  final List<T> items;
  final int index;
  final ValueChanged<int> onChanged;
  final Widget Function(BuildContext context, T item, bool isTop) cardBuilder;
  final ValueChanged<T>? onTap;

  const SwipeDeck({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.cardBuilder,
    this.onTap,
  });

  @override
  State<SwipeDeck<T>> createState() => SwipeDeckState<T>();
}

class SwipeDeckState<T> extends State<SwipeDeck<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  Animation<Offset>? _tween;
  Offset _drag = Offset.zero;
  bool _busy = false;
  double _width = 1;

  int get _n => widget.items.length;
  int _wrap(int i) => ((i % _n) + _n) % _n;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this)
      ..addListener(() {
        final t = _tween;
        if (t != null) setState(() => _drag = t.value);
      });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _animateTo(Offset to, Duration d, Curve curve) async {
    _tween = Tween(begin: _drag, end: to).animate(CurvedAnimation(parent: _anim, curve: curve));
    _anim.duration = d;
    await _anim.forward(from: 0);
    _tween = null;
  }

  /// Throw the top card off to one side and show the next one.
  Future<void> next({double direction = -1, double dy = 0}) async {
    if (_busy || _n < 2) return;
    _busy = true;
    HapticFeedback.selectionClick();
    await _animateTo(Offset(direction.sign * _width * 1.5, dy), const Duration(milliseconds: 260), Curves.easeIn);
    widget.onChanged(_wrap(widget.index + 1));
    setState(() => _drag = Offset.zero);
    _busy = false;
  }

  /// Bring the previous card back on top.
  Future<void> rewind() async {
    if (_busy || _n < 2) return;
    _busy = true;
    HapticFeedback.selectionClick();
    widget.onChanged(_wrap(widget.index - 1));
    setState(() => _drag = Offset(-_width * 1.4, -30));
    await _animateTo(Offset.zero, const Duration(milliseconds: 380), Curves.easeOutBack);
    _busy = false;
  }

  void _onEnd(DragEndDetails d) {
    if (_busy) return;
    final v = d.velocity.pixelsPerSecond;
    final far = _drag.dx.abs() > _width * 0.26;
    final fast = v.dx.abs() > 700;
    if (_n > 1 && (far || fast)) {
      final dir = fast ? v.dx : _drag.dx;
      next(direction: dir == 0 ? -1 : dir, dy: _drag.dy + v.dy * 0.08);
    } else {
      _animateTo(Offset.zero, const Duration(milliseconds: 320), Curves.easeOutBack);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      _width = c.maxWidth;
      final n = _n;
      if (n == 0) return const SizedBox.shrink();
      // How far the top card has gone (0 → 1): the cards behind move up as it leaves.
      final p = (_drag.dx.abs() / (_width * 0.5)).clamp(0.0, 1.0);
      final behind = math.min(2, n - 1);

      Widget layer(int depth, Widget child) {
        final d = depth - p; // slides toward the front while dragging
        return Transform.translate(
          offset: Offset(0, 14 * d),
          child: Transform.scale(scale: 1 - 0.05 * d, alignment: Alignment.bottomCenter, child: child),
        );
      }

      final top = widget.items[_wrap(widget.index)];
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (var k = behind; k >= 1; k--)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: k == 2 ? (0.5 + 0.5 * p) : 1,
                  child: layer(k, widget.cardBuilder(context, widget.items[_wrap(widget.index + k)], false)),
                ),
              ),
            ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap == null ? null : () => widget.onTap!(top),
              onPanUpdate: (d) {
                if (_busy || n < 2) return;
                _anim.stop();
                setState(() => _drag += Offset(d.delta.dx, d.delta.dy * 0.4));
              },
              onPanEnd: _onEnd,
              child: Transform.translate(
                offset: _drag,
                child: Transform.rotate(
                  angle: (_drag.dx / _width) * 0.32,
                  alignment: const Alignment(0, 1.6),
                  child: widget.cardBuilder(context, top, true),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
