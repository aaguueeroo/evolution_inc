// Banners (05 §5.10): one at a time above the dock, 4 s each (doubled above
// 130% text), tap to act, swipe to dismiss; a newer banner of the same kind
// replaces a queued one. And the stage moment.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

@immutable
final class BannerItem {
  const BannerItem({required this.kind, required this.text, this.icon, this.warning = false, this.onTap});

  final String kind;
  final String text;
  final GameIcon? icon;
  final bool warning;
  final VoidCallback? onTap;
}

final class BannerQueue extends ChangeNotifier {
  final List<BannerItem> _queue = [];
  BannerItem? _current;
  Timer? _timer;

  /// How long a banner shows; set by the screen from the text size.
  Duration showFor = AppMotion.banner;

  BannerItem? get current => _current;

  void add(BannerItem item) {
    _queue
      ..removeWhere((b) => b.kind == item.kind)
      ..add(item);
    if (_current == null) _next();
  }

  void dismiss() {
    _timer?.cancel();
    _current = null;
    _next();
  }

  void _next() {
    if (_queue.isEmpty) {
      notifyListeners();
      return;
    }
    _current = _queue.removeAt(0);
    _timer = Timer(showFor, dismiss);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final class BannerArea extends StatelessWidget {
  const BannerArea({super.key, required this.queue});

  final BannerQueue queue;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: queue,
        builder: (context, _) {
          final b = queue.current;
          return AnimatedSwitcher(
            duration: context.reduceMotion ? AppMotion.fast : AppMotion.medium,
            child: b == null
                ? const SizedBox.shrink()
                : Dismissible(
                    key: ValueKey(b),
                    onDismissed: (_) => queue.dismiss(),
                    child: AppBanner(item: b, onTap: () {
                      queue.dismiss();
                      b.onTap?.call();
                    }),
                  ),
          );
        },
      );
}

/// AppBanner (06 §8): raised surface, icon, one line; the warning style has a
/// yellow left edge.
final class AppBanner extends StatelessWidget {
  const AppBanner({super.key, required this.item, required this.onTap});

  final BannerItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.s),
        child: Semantics(
          liveRegion: true,
          button: item.onTap != null,
          child: Material(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.card),
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                  border: item.warning ? const Border(left: BorderSide(color: AppColors.warning, width: 4)) : null,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.m),
                child: Row(
                  children: [
                    if (item.icon != null) ...[
                      GameIconView(item.icon!, color: item.warning ? AppColors.warning : AppColors.accent, size: 20),
                      const SizedBox(width: AppSpace.m),
                    ],
                    Expanded(child: Text(item.text, style: AppType.body.copyWith(color: AppColors.textPrimary))),
                    if (item.onTap != null) const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// StageMoment (06 §8): a full-width card from the top for 3 s.
final class StageMoment extends StatelessWidget {
  const StageMoment({super.key, required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpace.screenMargin),
        child: Semantics(
          liveRegion: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpace.l),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.accent),
              boxShadow: AppElevation.shadow,
            ),
            child: Row(
              children: [
                const GameIconView(GameIcon.stage, color: AppColors.accent, size: 32),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: AppType.title),
                      const SizedBox(height: AppSpace.xs),
                      Text(line, style: AppType.body.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
