// CoachMark (08 §6.13, 06 §8): a small card with one tutorial beat, with Next
// and «Skip tutorial», and a pointer to what it speaks of.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import '../widgets/scroll_fade.dart';

/// Where a coach mark goes on the screen.
@immutable
final class CoachMarkPlace {
  const CoachMarkPlace(this.area, {this.pointer, this.target}) : assert((pointer == null) == (target == null));

  /// The card is as wide as this, and as tall as its text needs, up to all of
  /// it.
  final Rect area;

  /// Which way it points, at [target]: the card then lies along that side of
  /// [area], as near the target as it can. Null: at the top, pointing nowhere.
  final AxisDirection? pointer;
  final Offset? target;

  /// What [area] leaves the card: the pointer takes its strip.
  Rect get room {
    const depth = CoachMarkPointer.depth;
    return switch (pointer) {
      null => area,
      AxisDirection.up => Rect.fromLTRB(area.left, area.top + depth, area.right, area.bottom),
      AxisDirection.down => Rect.fromLTRB(area.left, area.top, area.right, area.bottom - depth),
      AxisDirection.left => Rect.fromLTRB(area.left + depth, area.top, area.right, area.bottom),
      AxisDirection.right => Rect.fromLTRB(area.left, area.top, area.right - depth, area.bottom),
    };
  }

  /// Where a card stands that asks for [height].
  Rect card(double height) {
    final room = this.room;
    final double given = math.min(height, math.max(0.0, room.height));
    final double top = switch (pointer) {
      null || AxisDirection.up => room.top,
      AxisDirection.down => room.bottom - given,
      _ => (target!.dy - given / 2).clamp(room.top, math.max(room.top, room.bottom - given)),
    };
    return Rect.fromLTWH(room.left, top, room.width, given);
  }

  @override
  bool operator ==(Object other) =>
      other is CoachMarkPlace && other.area == area && other.pointer == pointer && other.target == target;

  @override
  int get hashCode => Object.hash(area, pointer, target);
}

/// The coach mark over the whole screen; what it leaves free stays in reach.
final class CoachMarkLayer extends StatelessWidget {
  const CoachMarkLayer({super.key, required this.place, required this.child});

  final CoachMarkPlace place;
  final CoachMark child;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
        delegate: _Placing(place),
        children: [
          LayoutId(id: _Part.card, child: child),
          if (place.pointer case final direction?)
            LayoutId(id: _Part.pointer, child: IgnorePointer(child: CoachMarkPointer(direction))),
        ],
      );
}

enum _Part { card, pointer }

final class _Placing extends MultiChildLayoutDelegate {
  _Placing(this.place);

  final CoachMarkPlace place;

  @override
  void performLayout(Size size) {
    const depth = CoachMarkPointer.depth, breadth = CoachMarkPointer.breadth;
    final CoachMarkPlace(:pointer, :target) = place;
    final room = place.room;
    final card = place.card(layoutChild(
      _Part.card,
      BoxConstraints(minWidth: room.width, maxWidth: room.width, maxHeight: math.max(0, room.height)),
    ).height);
    positionChild(_Part.card, card.topLeft);
    if (pointer == null || target == null) return;
    layoutChild(_Part.pointer, BoxConstraints.loose(size));
    // Along the card's side, off its round corners.
    double along(double at, double from, double to) =>
        (at - breadth / 2).clamp(from + AppRadius.card, math.max(from + AppRadius.card, to - AppRadius.card - breadth));
    // It overlaps the card's border by its width, so they are one shape.
    const border = CoachMark._border;
    positionChild(
      _Part.pointer,
      switch (pointer) {
        AxisDirection.up => Offset(along(target.dx, card.left, card.right), card.top - depth + border),
        AxisDirection.down => Offset(along(target.dx, card.left, card.right), card.bottom - border),
        AxisDirection.left => Offset(card.left - depth + border, along(target.dy, card.top, card.bottom)),
        AxisDirection.right => Offset(card.right - border, along(target.dy, card.top, card.bottom)),
      },
    );
  }

  @override
  bool shouldRelayout(_Placing old) => old.place != place;
}

final class CoachMark extends StatelessWidget {
  const CoachMark({super.key, required this.text, required this.onNext, required this.onSkip, this.nextSound = SoundCue.tap});

  final String text;
  final VoidCallback onNext;
  final SoundCue nextSound;
  final VoidCallback onSkip;

  static const _padding = EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.s, AppSpace.xs);
  static const _textPadding = EdgeInsets.only(right: AppSpace.s);
  static const _skipPadding = EdgeInsets.only(right: AppSpace.m);
  static const _nextPadding = EdgeInsets.only(left: AppSpace.m, right: AppSpace.s);
  static const _border = 1.0;

  /// How tall a card so wide is with two lines of its [text] in sight, and
  /// with all of it. Of the same measures as [build].
  static ({double least, double whole}) heightsAt(BuildContext context, String text, double width) {
    final l10n = context.l10n, theme = Theme.of(context), scaler = MediaQuery.textScalerOf(context);
    Size sizeOf(String text, TextStyle? style, [double room = double.infinity]) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: theme.textTheme.bodyMedium!.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: room);
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final inside = width - 2 * _border - _padding.horizontal;
    final body = sizeOf(text, AppType.body, inside - _textPadding.horizontal).height;
    final skip = sizeOf(l10n.tutorialSkip, AppType.label), next = sizeOf(l10n.tutorialNext, AppType.button);
    final inRow = skip.width + _skipPadding.horizontal + next.width + _nextPadding.horizontal <= inside;
    double button(Size name) => math.max(AppSize.touchTarget, name.height);
    final buttons = inRow ? math.max(button(skip), button(next)) : button(skip) + button(next);
    final frame = 2 * _border + _padding.vertical + buttons;
    final twoLines = 2 * scaler.scale(AppType.body.fontSize!) * AppType.body.height!;
    return (least: frame + math.min(body, twoLines), whole: frame + body);
  }

  /// A button's name never takes height from the text above it.
  static Widget _oneLine(String name) => FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.accent, width: _border),
          boxShadow: AppElevation.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The text scrolls when large; its buttons are always in reach.
            Flexible(
              child: ScrollFade(
                child: SingleChildScrollView(
                  padding: _textPadding,
                  child: Text(text, style: AppType.body.copyWith(color: AppColors.textPrimary)),
                ),
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                TextButton(
                  onPressed: context.withSound(onSkip),
                  // In line with the text above it.
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: _skipPadding,
                  ),
                  child: _oneLine(l10n.tutorialSkip),
                ),
                TextButton(
                  onPressed: context.withSound(onNext, nextSound),
                  style: accentTextButton(padding: _nextPadding),
                  child: _oneLine(l10n.tutorialNext),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The triangle on the card's side: filled like the card, with its border on
/// the two outer edges.
final class CoachMarkPointer extends StatelessWidget {
  const CoachMarkPointer(this.direction, {super.key});

  final AxisDirection direction;

  static const depth = 9.0;
  static const breadth = 18.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: axisDirectionToAxis(direction) == Axis.vertical ? const Size(breadth, depth) : const Size(depth, breadth),
        painter: _PointerPainter(direction),
      );
}

final class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.direction);

  final AxisDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final (a, tip, b) = switch (direction) {
      AxisDirection.up => (size.bottomLeft(Offset.zero), size.topCenter(Offset.zero), size.bottomRight(Offset.zero)),
      AxisDirection.down => (Offset.zero, size.bottomCenter(Offset.zero), size.topRight(Offset.zero)),
      AxisDirection.left => (size.topRight(Offset.zero), size.centerLeft(Offset.zero), size.bottomRight(Offset.zero)),
      AxisDirection.right => (Offset.zero, size.centerRight(Offset.zero), size.bottomLeft(Offset.zero)),
    };
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(b.dx, b.dy);
    canvas
      ..drawPath(path, Paint()..color = AppColors.surfaceRaised)
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.direction != direction;
}
