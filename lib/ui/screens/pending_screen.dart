// A screen whose feature isn't built yet: its title and a way back. Each M2
// feature replaces its own (docs/features/_index.md, build order).

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

final class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          leading: BackButton(onPressed: () => Navigator.of(context).pop()),
          title: Text(title, style: AppType.title),
        ),
        body: const SizedBox.expand(),
      );
}
