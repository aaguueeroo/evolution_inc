// The sounds of the player's hand (09 §2.1): one per touch, chosen where the
// touch is. A button that submits a command, and a row that selects a land,
// have none: what they cause sounds by itself.

import 'package:flutter/widgets.dart';

import '../app/sound/sound_cue.dart';
import 'context_ext.dart';

export '../app/sound/sound_cue.dart' show SoundCue;

extension HandSounds on BuildContext {
  /// [action] with [cue] before it; null when there is no action.
  VoidCallback? withSound(VoidCallback? action, [SoundCue? cue = SoundCue.tap]) => action == null || cue == null
      ? action
      : () {
          readServices.sound.ui(cue);
          action();
        };

  /// Whether a screen reader is on. Our sounds of a touch are off then, and
  /// Android's own click is on: with it Flutter tells TalkBack of the touch.
  bool get readerOn => MediaQuery.accessibleNavigationOf(this);

  /// The tap a reader gives to a [Semantics] that hides its child, with the
  /// click the child would have given.
  VoidCallback? readerTap(VoidCallback? action) => action == null || !readerOn ? action : Feedback.wrapForTap(action, this);
}
