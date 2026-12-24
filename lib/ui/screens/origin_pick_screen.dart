// Origin pick (05 §5.2): a pager of origin cards; the button follows the
// visible card; the last origin played shows first.

import 'package:flutter/material.dart';

import '../../sim/sim.dart' show Difficulty;
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/origin_card.dart';

final class OriginPickScreen extends StatefulWidget {
  const OriginPickScreen({super.key});

  @override
  State<OriginPickScreen> createState() => _OriginPickScreenState();
}

final class _OriginPickScreenState extends State<OriginPickScreen> {
  late final PageController _pages;
  late int _index;

  @override
  void initState() {
    super.initState();
    final s = context.readServices;
    final last = s.content.origins.indexWhere((o) => o.id.value == s.settings.value.lastOrigin);
    _index = last < 0 ? 0 : last;
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final s = context.readServices;
    final origin = s.content.origins[_index];
    await s.settings.update((v) => v.copyWith(lastOrigin: origin.id.value));
    s.controller.newRun(origin.id, Difficulty.gentle);
    if (mounted) await Routes.placement(context);
  }

  void _go(int i) => _pages.animateToPage(
        i,
        duration: context.reduceMotion ? AppMotion.fast : AppMotion.medium,
        curve: AppMotion.mediumCurve,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final origins = context.services.content.origins;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: AppSize.hudHeight,
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.a11yBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const GameIconView(GameIcon.back, color: AppColors.textPrimary),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(l10n.originTitle, textAlign: TextAlign.center, style: AppType.title),
                    ),
                  ),
                  const SizedBox(width: AppSize.touchTarget),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: origins.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => Semantics(
                  label: l10n.a11yOriginPager('${i + 1}', '${origins.length}', context.tr(origins[i].name)),
                  child: OriginCard(origin: origins[i]),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < origins.length; i++)
                  GestureDetector(
                    onTap: () => _go(i),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s),
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        width: AppSpace.s,
                        height: AppSpace.s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _index ? AppColors.accent : AppColors.outline,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, AppSpace.xs, AppSpace.screenMargin, AppSpace.l),
              child: PrimaryButton(label: l10n.originChoose(context.tr(origins[_index].name)), onPressed: _choose),
            ),
          ],
        ),
      ),
    );
  }
}
