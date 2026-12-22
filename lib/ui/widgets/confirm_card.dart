// A question that ends or loses something (08 §6.1, §6.9): what is kept at
// the left, the destructive action at the right.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'buttons.dart';
import 'pointing_card.dart';

/// True: [confirm]; false: [keep]; null: closed with back.
Future<bool?> showConfirmCard(
  BuildContext context, {
  required String title,
  required String body,
  required String keep,
  required String confirm,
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
        ],
      ),
      actions: ButtonPair(
        left: SecondaryButton(label: keep, onPressed: () => Navigator.of(context).pop(false)),
        right: DestructiveButton(label: confirm, onPressed: () => Navigator.of(context).pop(true)),
      ),
    ),
  );
