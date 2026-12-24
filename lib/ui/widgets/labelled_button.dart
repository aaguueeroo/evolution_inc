// LabelledButton (08 §7.3): a control a screen reader says in its own words
// instead of reading what it shows.

import 'package:flutter/widgets.dart';

import '../sounds.dart';

final class LabelledButton extends StatelessWidget {
  const LabelledButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.builder,
    this.selected,
    this.expanded,
    this.sound = SoundCue.tap,
  });

  final String label;

  /// Null: it only informs, and is no button.
  final VoidCallback? onTap;

  /// What it shows, with the tap to give to its ink or its gesture: hiding
  /// that from the reader hides its action too, so this widget offers both.
  final Widget Function(VoidCallback? onTap) builder;

  /// Null: it can't be selected, or opened.
  final bool? selected;
  final bool? expanded;

  /// Null: what it does sounds by itself.
  final SoundCue? sound;

  @override
  Widget build(BuildContext context) {
    final tap = context.withSound(onTap, sound);
    return Semantics(
      button: tap != null,
      label: label,
      selected: selected,
      expanded: expanded,
      onTap: context.readerTap(tap),
      excludeSemantics: true,
      child: builder(tap),
    );
  }
}
