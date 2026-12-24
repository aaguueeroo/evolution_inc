// The vibrations a widget gives for the player's hand (09 §8). Those that
// answer the world come from the sound cues, never from a widget.

import 'package:flutter/widgets.dart';

import '../app/haptics.dart';
import 'context_ext.dart';

export '../app/haptics.dart' show Haptic;

void haptic(BuildContext context, Haptic kind) => context.readServices.haptics.hand(kind);
