// The arrow before a text that is good or bad news.

import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';

/// «▲ » for good news, «▼ » for bad, before a text that says it in words: the
/// screen reader skips it.
TextSpan directionMark({required bool good}) => TextSpan(
      text: good ? '▲ ' : '▼ ',
      semanticsLabel: '',
      style: TextStyle(color: good ? AppColors.accent : AppColors.danger),
    );
