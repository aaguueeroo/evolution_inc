// Several layouts of the same thing, from the roomiest to the tightest: only
// the first one that fits the height there is shows, or the last if none does.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

final class FirstThatFits extends MultiChildRenderObjectWidget {
  const FirstThatFits({super.key, required this.height, required super.children});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFirstThatFits(height);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFirstThatFits).height = height;

  @override
  MultiChildRenderObjectElement createElement() => _FirstThatFitsElement(this);
}

/// Tests, too, see only the one that shows.
final class _FirstThatFitsElement extends MultiChildRenderObjectElement {
  _FirstThatFitsElement(FirstThatFits super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final shown = (renderObject as _RenderFirstThatFits)._shown;
    children.where((child) => child.renderObject == shown).forEach(visitor);
  }
}

final class _ChildData extends ContainerBoxParentData<RenderBox> {}

final class _RenderFirstThatFits extends RenderBox with ContainerRenderObjectMixin<RenderBox, _ChildData> {
  _RenderFirstThatFits(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  RenderBox? _shown;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ChildData) child.parentData = _ChildData();
  }

  @override
  void performLayout() {
    var child = firstChild!;
    child.layout(constraints, parentUsesSize: true);
    while (child.size.height > _height && child != lastChild) {
      child = childAfter(child)!..layout(constraints, parentUsesSize: true);
    }
    _shown = child;
    size = child.size;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => _shown!.hitTest(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => context.paintChild(_shown!, offset);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => visitor(_shown!);
}
