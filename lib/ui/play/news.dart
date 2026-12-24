// News (08 §2.3): one line at a time at the bottom of the map, 4 s each (8 s
// above 130% text), tap for the place it names, swipe down to dismiss; a
// newer one of the same kind replaces a queued one. And the stage moment.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show BoxHitTestResult, RenderProxyBox;

import '../../app/map_controller.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import '../widgets/tap_ink.dart';

@immutable
final class NewsItem {
  const NewsItem({required this.kind, required this.text, this.icon, this.warning = false, this.showFor, this.onTap});

  final String kind;
  final String text;
  final GameIcon? icon;
  final bool warning;

  /// Longer than the queue's own time, for what must not be missed.
  final Duration? showFor;
  final VoidCallback? onTap;
}

final class NewsQueue extends ChangeNotifier {
  final List<NewsItem> _queue = [];
  NewsItem? _current;
  Timer? _timer;

  /// How long an item shows; set by the screen from the text size.
  Duration showFor = AppMotion.banner;

  NewsItem? get current => _current;

  /// While held (a card is up) nothing shows; the one it interrupts waits
  /// first in line.
  bool get held => _held;
  bool _held = false;
  set held(bool value) {
    if (value == _held) return;
    _held = value;
    if (value) {
      _timer?.cancel();
      if (_current != null) _queue.insert(0, _current!);
      _current = null;
      notifyListeners();
    } else {
      _next();
    }
  }

  void add(NewsItem item) {
    _queue
      ..removeWhere((b) => b.kind == item.kind)
      ..add(item);
    if (_current == null && !_held) _next();
  }

  void dismiss() {
    _timer?.cancel();
    _current = null;
    if (!_held) _next();
  }

  void _next() {
    if (_queue.isEmpty) {
      notifyListeners();
      return;
    }
    _current = _queue.removeAt(0);
    _timer = Timer(_current!.showFor ?? showFor, dismiss);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final class NewsArea extends StatelessWidget {
  const NewsArea({super.key, required this.queue, this.idle});

  final NewsQueue queue;

  /// What stands there while there is no news.
  final Widget? idle;

  static const _secondHalf = Interval(0.5, 1);

  @override
  Widget build(BuildContext context) => _PickupsThrough(
        map: context.services.map,
        child: ListenableBuilder(
          listenable: queue,
          builder: (context, _) {
            final item = queue.current;
            return AnimatedSwitcher(
              // Two halves: the old line goes before the new one comes.
              duration: (context.reduceMotion ? AppMotion.fast : AppMotion.medium) * 2,
              switchInCurve: _secondHalf,
              switchOutCurve: _secondHalf,
              child: item == null
                  ? idle ?? const SizedBox.shrink()
                  : Dismissible(
                      key: ValueKey(item),
                      direction: DismissDirection.down,
                      onDismissed: (_) => queue.dismiss(),
                      child: NewsLine(
                        item: item,
                        // The land it opens has its own sound.
                        onTap: context.withSound(() {
                          queue.dismiss();
                          item.onTap?.call();
                        }, item.onTap == null ? SoundCue.tap : null)!,
                      ),
                    ),
            );
          },
        ),
      );
}

/// Over the map, but not in the way of its bonuses: a touch on one is the
/// map's.
final class _PickupsThrough extends SingleChildRenderObjectWidget {
  const _PickupsThrough({required this.map, required super.child});

  final MapController map;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPickupsThrough(map);

  @override
  void updateRenderObject(BuildContext context, _RenderPickupsThrough renderObject) => renderObject.map = map;
}

final class _RenderPickupsThrough extends RenderProxyBox {
  _RenderPickupsThrough(this.map);

  MapController map;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !(map.pickupAt?.call(localToGlobal(position)) ?? false) && super.hitTest(result, position: position);
}

/// One line of news, as wide as its text.
final class NewsLine extends StatelessWidget {
  const NewsLine({super.key, required this.item, required this.onTap});

  final NewsItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppSize.maxTextScaleHud,
        child: Semantics(
          liveRegion: true,
          button: item.onTap != null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touchTarget, maxWidth: AppSize.newsMaxWidth),
              // The line at the bottom of its touch height.
              child: Align(
                alignment: Alignment.bottomCenter,
                widthFactor: 1,
                heightFactor: 1,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  constraints: const BoxConstraints(minHeight: AppSize.newsHeight),
                  decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
                  foregroundDecoration: BoxDecoration(
                    border: item.warning ? const Border(left: BorderSide(color: AppColors.warning, width: 4)) : null,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.xs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.icon != null) ...[
                        GameIconView(item.icon!, color: item.warning ? AppColors.warning : AppColors.accent, size: 20),
                        const SizedBox(width: AppSpace.s),
                      ],
                      Flexible(
                        child: Text(
                          item.text,
                          // Two on a phone; a third beside a panel, before
                          // the name of a land is cut.
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.label.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// StageMoment (08 §6.4): a card under the strip for 3 s. Tap: what comes
/// next.
final class StageMoment extends StatelessWidget {
  const StageMoment({super.key, required this.title, required this.line, required this.onTap});

  final String title;
  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        button: true,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppElevation.shadow),
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: const BorderSide(color: AppColors.accent),
            ),
            clipBehavior: Clip.antiAlias,
            child: TapInk(
              onTap: context.withSound(onTap, SoundCue.open),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.m),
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
                          Text(line, style: AppType.label.copyWith(color: AppColors.textPrimary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
