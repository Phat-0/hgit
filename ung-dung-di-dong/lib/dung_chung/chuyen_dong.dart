import 'dart:async';
import 'package:flutter/material.dart';

class HangHienDan {
  final _clock = Stopwatch()..start();
  int _next = 0;

  Duration reserve() {
    final now = _clock.elapsedMilliseconds;
    final delay = _next > now ? _next - now : 0;
    _next = now + delay + 85;
    return Duration(milliseconds: delay);
  }
}

class HienDan extends StatefulWidget {
  const HienDan({super.key, required this.child, this.delay = Duration.zero, this.nextDelay});
  final Duration Function()? nextDelay;
  final Widget child;
  final Duration delay;
  @override
  State<HienDan> createState() => _HienDanState();
}

class _HienDanState extends State<HienDan> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 270),
  );
  late final Animation<double> curve = CurvedAnimation(
    parent: controller,
    curve: Curves.easeOutCubic,
  );
  bool scheduled = false;
  Timer? entrance;
  ScrollPosition? position;
  void check() {
    if (!mounted || controller.value > 0 || entrance != null || !TickerMode.of(context)) return;
    if (MediaQuery.of(context).disableAnimations) {
      controller.value = 1;
      return;
    }
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final origin = box.localToGlobal(Offset.zero);
      final screen = Offset.zero & MediaQuery.sizeOf(context);
      if (screen.overlaps(origin & box.size)) {
        final delay = widget.nextDelay?.call() ?? widget.delay;
        if (delay == Duration.zero) {
          controller.forward();
        } else {
          entrance = Timer(delay, () {
            entrance = null;
            if (mounted && TickerMode.of(context)) controller.forward();
          });
        }
      }
    }
  }

  void schedule() {
    if (scheduled) return;
    scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduled = false;
      check();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    position?.removeListener(schedule);
    position = Scrollable.maybeOf(context)?.position;
    position?.addListener(schedule);
    schedule();
  }

  @override
  void dispose() {
    entrance?.cancel();
    position?.removeListener(schedule);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    schedule();
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(-.025, -.025), end: Offset.zero).animate(curve),
        child: widget.child,
      ),
    );
  }
}
