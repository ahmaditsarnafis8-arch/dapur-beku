import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_spacing.dart';
import '../../state/app_controller.dart';
import 'ai_assistive_button.dart';

/// Pembungkus tombol AssistiveTouch Agent AI agar dapat digeser bebas di area
/// aman, snap ke tepi kiri/kanan terdekat, dan menyimpan posisi per akun.
class DraggableAssistiveButton extends StatefulWidget {
  const DraggableAssistiveButton({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    this.onNavigateRestock,
    this.onNavigateJadwalKirim,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback? onNavigateRestock;
  final VoidCallback? onNavigateJadwalKirim;

  static const double buttonSize = 54;
  static const double edgeMargin = 16;
  static const double topMargin = 8;
  static const Duration snapDuration = Duration(milliseconds: 200);

  @override
  State<DraggableAssistiveButton> createState() =>
      _DraggableAssistiveButtonState();
}

class _DraggableAssistiveButtonState extends State<DraggableAssistiveButton> {
  double? _savedFx;
  double? _savedFy;
  bool _isDragging = false;
  double? _dragX;
  double? _dragY;
  String _loadedUserId = '';

  String get _userId =>
      widget.controller.authRepo.currentUser?.id ??
      widget.controller.settings.id;

  String _xKey(String userId) => 'ai_assistive_btn_fx_$userId';
  String _yKey(String userId) => 'ai_assistive_btn_fy_$userId';

  @override
  void initState() {
    super.initState();
    _loadSavedPosition();
  }

  @override
  void didUpdateWidget(covariant DraggableAssistiveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_userId != _loadedUserId) {
      _savedFx = null;
      _savedFy = null;
      _dragX = null;
      _dragY = null;
      _isDragging = false;
      _loadSavedPosition();
    }
  }

  Future<void> _loadSavedPosition() async {
    final uid = _userId;
    _loadedUserId = uid;
    try {
      final prefs = await SharedPreferences.getInstance();
      final fx = prefs.getDouble(_xKey(uid));
      final fy = prefs.getDouble(_yKey(uid));
      if (!mounted || uid != _userId) return;
      if (fx != null && fy != null) {
        setState(() {
          _savedFx = fx;
          _savedFy = fy;
        });
      }
    } catch (_) {
      // Abaikan jika storage belum tersedia (misalnya di lingkungan test tertentu).
    }
  }

  Future<void> _persistPosition(String uid, double fx, double fy) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_xKey(uid), fx);
      await prefs.setDouble(_yKey(uid), fy);
    } catch (_) {
      // Abaikan kegagalan I/O lokal non-kritis.
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        const size = DraggableAssistiveButton.buttonSize;
        const margin = DraggableAssistiveButton.edgeMargin;

        final minX = margin;
        final maxX = math.max(minX, width - size - margin);
        final minY = padding.top + DraggableAssistiveButton.topMargin;
        final maxY = math.max(
          minY,
          height - size - AppSpacing.navClearance - padding.bottom,
        );

        final double resolvedX;
        final double resolvedY;
        if (_isDragging && _dragX != null && _dragY != null) {
          resolvedX = _dragX!.clamp(minX, maxX);
          resolvedY = _dragY!.clamp(minY, maxY);
        } else if (_savedFx != null && _savedFy != null) {
          resolvedX = _savedFx! < 0.5 ? minX : maxX;
          resolvedY = (_savedFy! * height).clamp(minY, maxY);
        } else {
          resolvedX = maxX;
          resolvedY = maxY;
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedPositioned(
              duration: _isDragging
                  ? Duration.zero
                  : DraggableAssistiveButton.snapDuration,
              curve: Curves.easeOutCubic,
              left: resolvedX,
              top: resolvedY,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) {
                  setState(() {
                    _isDragging = true;
                    _dragX = resolvedX;
                    _dragY = resolvedY;
                  });
                },
                onPanUpdate: (details) {
                  setState(() {
                    final nextX = (_dragX ?? resolvedX) + details.delta.dx;
                    final nextY = (_dragY ?? resolvedY) + details.delta.dy;
                    _dragX = nextX.clamp(minX, maxX);
                    _dragY = nextY.clamp(minY, maxY);
                  });
                },
                onPanEnd: (_) => _finishDrag(
                  width: width,
                  height: height,
                  minX: minX,
                  maxX: maxX,
                  minY: minY,
                  maxY: maxY,
                  fallbackX: resolvedX,
                  fallbackY: resolvedY,
                ),
                onPanCancel: () => _finishDrag(
                  width: width,
                  height: height,
                  minX: minX,
                  maxX: maxX,
                  minY: minY,
                  maxY: maxY,
                  fallbackX: resolvedX,
                  fallbackY: resolvedY,
                ),
                child: RepaintBoundary(
                  child: AiAssistiveButton(
                    controller: widget.controller,
                    onNavigateTab: widget.onNavigateTab,
                    onNavigateRestock: widget.onNavigateRestock,
                    onNavigateJadwalKirim: widget.onNavigateJadwalKirim,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _finishDrag({
    required double width,
    required double height,
    required double minX,
    required double maxX,
    required double minY,
    required double maxY,
    required double fallbackX,
    required double fallbackY,
  }) {
    final currentX = (_dragX ?? fallbackX).clamp(minX, maxX);
    final currentY = (_dragY ?? fallbackY).clamp(minY, maxY);
    final centerX = currentX + DraggableAssistiveButton.buttonSize / 2;
    final snappedX = centerX < (width / 2) ? minX : maxX;

    final fx = width > 0
        ? ((snappedX + DraggableAssistiveButton.buttonSize / 2) / width).clamp(
            0.0,
            1.0,
          )
        : 1.0;
    final fy = height > 0 ? (currentY / height).clamp(0.0, 1.0) : 1.0;

    setState(() {
      _isDragging = false;
      _dragX = null;
      _dragY = null;
      _savedFx = fx;
      _savedFy = fy;
    });

    _persistPosition(_userId, fx, fy);
  }
}
