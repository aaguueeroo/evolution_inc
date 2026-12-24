// From the system's launch screen to the first screen of a cold start: the
// same mark, at the same place and size, fades out while the screen fades in
// (docs/features/shell/app-icon-and-splash.md).

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import 'context_ext.dart';

/// Rendered by `tool/brand/render.py`, like the launch screens' own.
const _mark = AssetImage('assets/brand/launch_mark.png');

/// Decodes the mark before the first frame, while the launch screen is still
/// up, so it doesn't blink. It never fails: at worst the mark comes late.
Future<void> loadLaunchMark() {
  final loaded = Completer<void>();
  final stream = _mark.resolve(
    ImageConfiguration(bundle: rootBundle, devicePixelRatio: PlatformDispatcher.instance.implicitView?.devicePixelRatio),
  );
  late final ImageStreamListener listener;
  void done() {
    stream.removeListener(listener);
    if (!loaded.isCompleted) loaded.complete();
  }

  listener = ImageStreamListener((image, _) {
    image.dispose();
    done();
  }, onError: (_, _) => done());
  stream.addListener(listener);
  return loaded.future;
}

/// Goes around the app's first screen, which works from the first frame. It
/// plays once, when created; with reduce motion, not at all.
final class LaunchHandover extends StatefulWidget {
  const LaunchHandover({super.key, required this.child});

  final Widget child;

  @override
  State<LaunchHandover> createState() => _LaunchHandoverState();
}

final class _LaunchHandoverState extends State<LaunchHandover> with SingleTickerProviderStateMixin {
  /// The launch screens' size, in pt and dp.
  static const _markSize = 128.0;

  late final AnimationController _fade = AnimationController(vsync: this, duration: AppMotion.slow)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(() {});
    });
  late final CurvedAnimation _screen = CurvedAnimation(parent: _fade, curve: AppMotion.slowCurve);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.reduceMotion ? _fade.value = 1 : _fade.forward();
  }

  @override
  void dispose() {
    _screen.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.canvas,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FadeTransition(opacity: _screen, alwaysIncludeSemantics: true, child: widget.child),
            if (!_fade.isCompleted)
              IgnorePointer(
                child: FadeTransition(
                  opacity: ReverseAnimation(_screen),
                  child: const Center(child: Image(image: _mark, width: _markSize, height: _markSize, excludeFromSemantics: true)),
                ),
              ),
          ],
        ),
      );
}
