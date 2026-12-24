import 'package:flutter/material.dart';

/// An [InkWell] without the click Android adds to a touch: the game has its
/// own sounds, and their setting. Buttons say the same in the theme.
final class TapInk extends InkWell {
  const TapInk({super.key, super.onTap, super.borderRadius, super.highlightColor, super.child}) : super(enableFeedback: false);
}
