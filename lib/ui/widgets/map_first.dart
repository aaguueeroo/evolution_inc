// What opens or moves over the map: the touches there that are still the
// map's (08 §2.3, §3).

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../app/map_controller.dart';
import '../../theme/map_tokens.dart';
import '../context_ext.dart';

/// Leaves a touch to the map under [child] where the second tap of a double
/// tap may still come; any other touch is the child's at once.
final class MapFirst extends StatelessWidget {
  const MapFirst({super.key, this.bonuses = false, required this.child});

  /// Whether a touch on a bonus under it is the map's too: for what passes
  /// over the map in a moment, not for a panel that hides it.
  final bool bonuses;
  final Widget child;

  @override
  Widget build(BuildContext context) => _MapFirst(map: context.services.map, bonuses: bonuses, child: child);
}

final class _MapFirst extends SingleChildRenderObjectWidget {
  const _MapFirst({required this.map, required this.bonuses, required super.child});

  final MapController map;
  final bool bonuses;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMapFirst(map, bonuses);

  @override
  void updateRenderObject(BuildContext context, _RenderMapFirst renderObject) => renderObject
    ..map = map
    ..bonuses = bonuses;
}

final class _RenderMapFirst extends RenderProxyBox {
  _RenderMapFirst(this.map, this.bonuses);

  MapController map;
  bool bonuses;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final point = localToGlobal(position), second = map.secondTapAt;
    if (second != null && (point - second).distance < MapCameraSize.doubleTapReach) return false;
    if (bonuses && (map.pickupAt?.call(point) ?? false)) return false;
    return super.hitTest(result, position: position);
  }
}
