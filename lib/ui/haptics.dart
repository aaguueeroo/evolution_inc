// The vibration of a touch whose sound has none (09 §8): declining an offer.
// The rest come with the sound cues.

import 'package:flutter/widgets.dart';

import '../app/haptics.dart';
import 'context_ext.dart';

export '../app/haptics.dart' show Haptic;

void haptic(BuildContext context, Haptic kind) => context.readServices.haptics.hand(kind);
