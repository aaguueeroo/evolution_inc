// The order a screen reader goes through the parts of a screen (08 §7.3),
// whatever is painted over what.

import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/widgets.dart';

final class ReadingOrder extends StatelessWidget {
  const ReadingOrder(this.order, {super.key, required this.child});

  /// Against the other parts of the same screen.
  final double order;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, explicitChildNodes: true, sortKey: OrdinalSortKey(order), child: child);
}
