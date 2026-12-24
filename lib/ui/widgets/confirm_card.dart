// A question that ends or loses something (08 §6.1, §6.9): what is kept at
// the left, the destructive action at the right.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../sounds.dart';
import 'buttons.dart';
import 'pointing_card.dart';

/// [detail] goes under [body]. True: [confirm]; false: [keep]; null: closed with back. No [confirmSound]
/// when what it confirms sounds by itself.
Future<bool?> showConfirmCard(
  BuildContext context, {
  required String title,
  required String body,
  Widget? detail,
  required String keep,
  required String confirm,
  SoundCue? confirmSound = SoundCue.tap,
}) =>
    showGameCard<bool>(
    context,
    scrim: true,
    builder: (context) => PointingCard.centered(
      label: title,
      width: AppSize.confirmCardWidth,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: AppType.title)),
          const SizedBox(height: AppSpace.s),
          Text(body, style: AppType.body),
          ?detail,
        ],
      ),
      actions: ButtonPair(
        left: SecondaryButton(label: keep, onPressed: () => Navigator.of(context).pop(false)),
        right: DestructiveButton(label: confirm, sound: confirmSound, onPressed: () => Navigator.of(context).pop(true)),
      ),
    ),
  );
