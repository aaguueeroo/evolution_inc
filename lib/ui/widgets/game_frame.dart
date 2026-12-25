// The landscape frame's measures for this screen (08 §2): the inset shared by
// both sides, and what takes its wider size from 740 pt on.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';

@immutable
final class GameFrame {
  const GameFrame({required this.size, required this.padding});

  factory GameFrame.of(BuildContext context) =>
      GameFrame(size: MediaQuery.sizeOf(context), padding: MediaQuery.paddingOf(context));

  final Size size;
  final EdgeInsets padding;

  bool get wide => size.width >= AppSize.wideScreen;
  bool get tall => size.height >= AppSize.tallScreen;
  bool get tablet => size.shortestSide >= AppSize.tabletShortestSide;

  /// The larger side inset, used on both sides, so nothing moves when the
  /// phone is turned round (LX-13).
  double get inset => math.max(padding.left, padding.right);

  double get side => inset > 0 ? inset : AppSpace.s;
  double get bottom => padding.bottom;

  /// The side margin of a full page's content (08 §6.2).
  double get pageMargin => inset > 0 ? inset : AppSpace.m;

  /// Where the strip and its era line end.
  double get stripBottom => padding.top + AppSize.stripHeight + AppSize.eraLine;

  double get cornerBottom => bottom + AppSpace.s;

  double get panelWidth => tablet ? AppSize.panelWidthTablet : (wide ? AppSize.panelWidthWide : AppSize.panelWidth);

  /// A panel paints through the inset.
  double get panelTotal => panelWidth + inset;

  /// The pane beside the gene trees; it paints through the inset too.
  double get genePaneTotal => (wide ? AppSize.genePaneWidthWide : AppSize.genePaneWidth) + inset;

  double get cardWidth => wide ? AppSize.cardWidthWide : AppSize.cardWidth;
  double get cardMargin => inset > 0 ? inset + AppSpace.l : AppSpace.m;

  /// What the chrome covers of a map drawn edge to edge, with [right] taken
  /// by a panel or a card (08 §2, free map area).
  EdgeInsets cover({double? right}) =>
      EdgeInsets.fromLTRB(side, stripBottom + 1, right ?? side, cornerBottom);

  @override
  bool operator ==(Object other) => other is GameFrame && other.size == size && other.padding == padding;

  @override
  int get hashCode => Object.hash(size, padding);
}
