import 'package:flutter/material.dart';

/// Menampilkan dialog di tengah layar dengan transisi fade + scale (0.9 -> 1.0),
/// 300 ms masuk (easeOutCubic) dan 200 ms keluar (easeInCubic).
Future<T?> showCenteredScaleDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final barrierLabel = MaterialLocalizations.of(context).modalBarrierDismissLabel;
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    _CenteredScaleDialogRoute<T>(
      builder: builder,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      disableAnimations: disableAnimations,
    ),
  );
}

class _CenteredScaleDialogRoute<T> extends PopupRoute<T> {
  _CenteredScaleDialogRoute({
    required this.builder,
    required bool barrierDismissible,
    required String barrierLabel,
    required this.disableAnimations,
  }) : _barrierDismissible = barrierDismissible,
       _barrierLabel = barrierLabel;

  final WidgetBuilder builder;
  final bool _barrierDismissible;
  final String _barrierLabel;
  final bool disableAnimations;

  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => _barrierDismissible;

  @override
  String? get barrierLabel => _barrierLabel;

  @override
  Duration get transitionDuration =>
      disableAnimations ? Duration.zero : const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration =>
      disableAnimations ? Duration.zero : const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Builder(builder: builder);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (disableAnimations || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return _ScaleFadeDialogTransition(animation: animation, child: child);
  }
}

class _ScaleFadeDialogTransition extends StatefulWidget {
  const _ScaleFadeDialogTransition({
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  State<_ScaleFadeDialogTransition> createState() =>
      _ScaleFadeDialogTransitionState();
}

class _ScaleFadeDialogTransitionState
    extends State<_ScaleFadeDialogTransition> {
  static final Tween<double> _scaleTween = Tween<double>(begin: 0.9, end: 1.0);
  late CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    _curved = _buildCurve(widget.animation);
  }

  @override
  void didUpdateWidget(covariant _ScaleFadeDialogTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curved.dispose();
      _curved = _buildCurve(widget.animation);
    }
  }

  CurvedAnimation _buildCurve(Animation<double> parent) => CurvedAnimation(
    parent: parent,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: ScaleTransition(
        scale: _scaleTween.animate(_curved),
        child: widget.child,
      ),
    );
  }
}
