// CoachMark (05 §7, 06 §8): a small card with one tutorial beat, pointing
// at an element of the strip or the Genes button (or at a region the map outlines), with
// Next and «Skip tutorial».

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../context_ext.dart';

final class CoachMark extends StatefulWidget {
  const CoachMark({super.key, required this.text, required this.onNext, required this.onSkip, this.target, this.pointUp = true});

  final String text;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  /// The element it points at; null when the map outlines the target.
  final GlobalKey? target;

  /// The pointer on top (the target is above) or under the card.
  final bool pointUp;

  @override
  State<CoachMark> createState() => _CoachMarkState();
}

final class _CoachMarkState extends State<CoachMark> {
  double? _pointerX;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(CoachMark old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  /// The target's center, in the card's coordinates.
  void _measure() {
    if (!mounted) return;
    final me = context.findRenderObject() as RenderBox?;
    final target = widget.target?.currentContext?.findRenderObject() as RenderBox?;
    if (me == null || target == null || !me.hasSize || !target.hasSize) {
      if (_pointerX != null) setState(() => _pointerX = null);
      return;
    }
    // In the card's coordinates: the card sits inside the screen margin.
    final x = me.globalToLocal(target.localToGlobal(target.size.center(Offset.zero))).dx - AppSpace.screenMargin;
    final width = me.size.width - 2 * AppSpace.screenMargin;
    final clamped = x.clamp(AppRadius.card + _pointer, width - AppRadius.card - _pointer);
    if (clamped != _pointerX) setState(() => _pointerX = clamped);
  }

  static const double _pointer = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pointer = _pointerX == null
        ? const SizedBox(height: _pointer)
        : SizedBox(
            height: _pointer,
            width: double.infinity,
            child: CustomPaint(painter: _PointerPainter(x: _pointerX!, up: widget.pointUp)),
          );
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.s, AppSpace.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.accent),
        boxShadow: AppElevation.shadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The text scrolls when large; its buttons are always in reach.
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(right: AppSpace.s),
              child: Text(widget.text, style: AppType.body.copyWith(color: AppColors.textPrimary)),
            ),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.end,
            children: [
              TextButton(
                onPressed: widget.onSkip,
                style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary, textStyle: AppType.label),
                child: Text(l10n.tutorialSkip),
              ),
              TextButton(
                onPressed: widget.onNext,
                style: TextButton.styleFrom(foregroundColor: AppColors.accent, textStyle: AppType.button),
                child: Text(l10n.tutorialNext),
              ),
            ],
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin, vertical: AppSpace.s),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.pointUp ? [pointer, Flexible(child: card)] : [Flexible(child: card), pointer],
        ),
      ),
    );
  }
}

final class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.x, required this.up});

  final double x;
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final path = up
        ? (Path()
          ..moveTo(x - h, h)
          ..lineTo(x, 0)
          ..lineTo(x + h, h)
          ..close())
        : (Path()
          ..moveTo(x - h, 0)
          ..lineTo(x, h)
          ..lineTo(x + h, 0)
          ..close());
    canvas.drawPath(path, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.x != x || old.up != up;
}
