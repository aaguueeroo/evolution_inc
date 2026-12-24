// PointingCard (08 §6.8): a card docked at the right that points at lands on
// the map, which stays visible and still; its text scrolls, and fades out
// while there is more below; its buttons don't. And the centered cards: the
// same surface over the middle.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../context_ext.dart';
import 'game_frame.dart';
import 'scroll_fade.dart';

/// Opens a card over the game: nothing below reacts until it closes. Without
/// [scrim] the map stays in full light. At first it takes no touches: they
/// were meant for what was there before.
Future<T?> showGameCard<T>(BuildContext context, {required WidgetBuilder builder, bool scrim = false, bool dismissible = false}) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierLabel: context.l10n.a11yClose,
      barrierColor: scrim ? AppColors.scrim : AppColors.none,
      transitionDuration: context.reduceMotion ? AppMotion.fast : AppMotion.medium,
      transitionBuilder: (context, a, _, child) {
        final curve = a.drive(CurveTween(curve: AppMotion.mediumCurve));
        return FadeTransition(
          opacity: a,
          child: context.reduceMotion
              ? child
              : AnimatedBuilder(
                  animation: curve,
                  builder: (context, child) => Transform.translate(offset: Offset(AppSpace.xl * (1 - curve.value), 0), child: child),
                  child: child,
                ),
        );
      },
      pageBuilder: (context, _, _) => _HeldAtFirst(child: Builder(builder: builder)),
    );

/// Takes every touch itself for [AppMotion.cardHold]. An [AbsorbPointer] would
/// also hold a screen reader's actions, which are never meant for another card.
final class _HeldAtFirst extends StatefulWidget {
  const _HeldAtFirst({required this.child});

  final Widget child;

  @override
  State<_HeldAtFirst> createState() => _HeldAtFirstState();
}

final class _HeldAtFirstState extends State<_HeldAtFirst> {
  bool _held = true;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(AppMotion.cardHold, () => setState(() => _held = false));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [widget.child, if (_held) const Listener(behavior: HitTestBehavior.opaque)],
      );
}

final class PointingCard extends StatelessWidget {
  /// Docked at the right, between the strip and the bottom.
  const PointingCard({super.key, required this.label, this.header, required this.body, required this.actions, this.needsAnswer = false})
      : _centeredWidth = null,
        highlighted = false;

  /// In the middle of the screen, [width] wide.
  const PointingCard.centered({
    super.key,
    required this.label,
    required this.body,
    required this.actions,
    required double width,
    this.highlighted = false,
    this.needsAnswer = false,
  })  : header = null,
        _centeredWidth = width;

  /// Read when the card opens: its title and the places it is about.
  final String label;

  /// Always in sight, over the text that scrolls.
  final Widget? header;
  final Widget body;
  final Widget actions;

  /// Only its buttons close it: back does nothing.
  final bool needsAnswer;

  /// An accent border, for good news.
  final bool highlighted;
  final double? _centeredWidth;

  @override
  Widget build(BuildContext context) {
    final f = GameFrame.of(context);
    final centered = _centeredWidth != null;
    // A small phone has no height to spare.
    final tight = !f.wide;
    final card = Padding(
      padding: EdgeInsets.fromLTRB(f.side, f.stripBottom + AppSpace.s, centered ? f.side : f.cardMargin, f.bottom + AppSpace.s),
      child: Align(
        alignment: centered ? Alignment.center : Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _centeredWidth ?? f.cardWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: label,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: AppElevation.shadow,
              ),
              child: Material(
                color: AppColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  side: BorderSide(color: highlighted ? AppColors.accent : AppColors.outline),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: tight ? AppSpace.m : AppSpace.l),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?header,
                      Flexible(child: ScrollFade(child: SingleChildScrollView(child: body))),
                      SizedBox(height: tight ? AppSpace.s : AppSpace.m),
                      actions,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return needsAnswer ? PopScope(canPop: false, child: card) : card;
  }
}
