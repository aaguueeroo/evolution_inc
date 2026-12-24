// What opens or moves over the map right after a tap on it: the second tap of
// a double tap is still the map's (08 §3).

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../app/map_controller.dart';
import '../../theme/map_tokens.dart';
import '../context_ext.dart';

/// Leaves a touch to the map under [child] where the second tap of a double
/// tap may still come; any other touch is the child's at once.
final class MapFirst extends StatelessWidget {
  const MapFirst({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _MapFirst(map: context.services.map, child: child);
}

final class _MapFirst extends SingleChildRenderObjectWidget {
  const _MapFirst({required this.map, required super.child});

  final MapController map;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMapFirst(map);

  @override
  void updateRenderObject(BuildContext context, _RenderMapFirst renderObject) => renderObject.map = map;
}

final class _RenderMapFirst extends RenderProxyBox {
  _RenderMapFirst(this.map);

  MapController map;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final second = map.secondTapAt;
    if (second != null && (localToGlobal(position) - second).distance < MapCameraSize.doubleTapReach) return false;
    return super.hitTest(result, position: position);
  }
}
