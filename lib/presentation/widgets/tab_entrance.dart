import 'package:flutter/material.dart';

import 'tab_entrance_timeline.dart';

export 'tab_entrance_timeline.dart';

/// Menyediakan `Animation<double>` masuk tab saat ini ke widget `StaggerItem`
/// tanpa memicu rebuild subtree layar pada setiap frame.
class TabEntranceScope extends InheritedWidget {
  const TabEntranceScope({
    super.key,
    required this.animation,
    required this.disableAnimations,
    required super.child,
  });

  final Animation<double> animation;
  final bool disableAnimations;

  static TabEntranceScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TabEntranceScope>();
  }

  @override
  bool updateShouldNotify(covariant TabEntranceScope oldWidget) {
    return oldWidget.animation != animation ||
        oldWidget.disableAnimations != disableAnimations;
  }
}

/// Pembungkus animasi masuk untuk satu tab di dalam `IndexedStack`.
///
/// Animasi hanya diputar saat tampilan pertama tab aktif atau saat `isActive`
/// berubah dari `false` ke `true`. Rebuild biasa (mis. dari Realtime) tidak
/// memutar ulang animasi.
class TabEntrance extends StatefulWidget {
  const TabEntrance({
    super.key,
    required this.isActive,
    required this.slideDirection,
    required this.child,
  });

  final bool isActive;

  /// `> 0` jika berpindah ke indeks tab lebih besar (dari kanan),
  /// `< 0` jika lebih kecil (dari kiri), `0` untuk tampilan awal.
  final int slideDirection;

  final Widget child;

  @override
  State<TabEntrance> createState() => _TabEntranceState();
}

class _TabEntranceState extends State<TabEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _pageFadeAnim;
  late final CurvedAnimation _pageMotionAnim;
  bool _initialChecked = false;
  int _activeDirection = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TabEntranceTimeline.totalDuration,
      value: widget.isActive ? 0.0 : 1.0,
    );
    _pageFadeAnim = CurvedAnimation(
      parent: _controller,
      curve: TabEntranceTimeline.pageFade,
    );
    _pageMotionAnim = CurvedAnimation(
      parent: _controller,
      curve: TabEntranceTimeline.pageMotion,
    );
    _activeDirection = widget.slideDirection;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _initialChecked = true;
      _controller.value = 1.0;
      return;
    }
    if (!_initialChecked) {
      _initialChecked = true;
      if (widget.isActive) {
        _activeDirection = widget.slideDirection;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant TabEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.value = 1.0;
      return;
    }
    if (!oldWidget.isActive && widget.isActive) {
      _activeDirection = widget.slideDirection;
      _controller.forward(from: 0.0);
    } else if (oldWidget.isActive && !widget.isActive) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _pageFadeAnim.dispose();
    _pageMotionAnim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final scopedChild = TabEntranceScope(
      animation: _controller,
      disableAnimations: disableAnimations,
      // Animasi berulang di tab tersembunyi (mis. titik countdown) dijeda.
      child: TickerMode(enabled: widget.isActive, child: widget.child),
    );

    if (disableAnimations) {
      return scopedChild;
    }

    final scaleAnim = Tween<double>(
      begin: TabEntranceTimeline.pageScaleBegin,
      end: 1.0,
    ).animate(_pageMotionAnim);
    final startOffsetX = TabEntranceTimeline.pageInitialOffsetX(
      _activeDirection,
    );

    return RepaintBoundary(
      child: FadeTransition(
        opacity: _pageFadeAnim,
        child: ScaleTransition(
          scale: scaleAnim,
          child: AnimatedBuilder(
            animation: _pageMotionAnim,
            builder: (context, child) {
              final dx = startOffsetX * (1.0 - _pageMotionAnim.value);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: scopedChild,
          ),
        ),
      ),
    );
  }
}

/// Elemen isi di dalam `TabEntrance` yang masuk berurutan (fade + naik 14 dp).
/// Aman dipakai di luar `TabEntrance` (langsung tampil tanpa animasi).
class StaggerItem extends StatefulWidget {
  const StaggerItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<StaggerItem> createState() => _StaggerItemState();
}

class _StaggerItemState extends State<StaggerItem> {
  TabEntranceScope? _scope;
  CurvedAnimation? _itemAnim;
  int? _boundIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant StaggerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final nextScope = TabEntranceScope.maybeOf(context);
    if (nextScope == null || nextScope.disableAnimations) {
      _itemAnim?.dispose();
      _itemAnim = null;
      _scope = nextScope;
      _boundIndex = widget.index;
      return;
    }

    if (_scope?.animation == nextScope.animation &&
        _boundIndex == widget.index &&
        _itemAnim != null) {
      return;
    }

    _itemAnim?.dispose();
    _scope = nextScope;
    _boundIndex = widget.index;
    _itemAnim = CurvedAnimation(
      parent: nextScope.animation,
      curve: TabEntranceTimeline.staggerItem(widget.index),
    );
  }

  @override
  void dispose() {
    _itemAnim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = _itemAnim;
    if (anim == null) return widget.child;

    return FadeTransition(
      opacity: anim,
      child: AnimatedBuilder(
        animation: anim,
        builder: (context, child) {
          final dy = TabEntranceTimeline.staggerItemOffsetYPx * (1.0 - anim.value);
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: widget.child,
      ),
    );
  }
}
