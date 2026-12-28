import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/content_filter.dart';
import '../../core/utils/error_message.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/blizzard_controller.dart';
import '../widgets/about_sheet.dart';
import '../widgets/liquid_glass.dart';
import 'login_intro_timeline.dart';

export 'login_intro_timeline.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authRepo});

  final AuthRepository authRepo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _storeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  late final AnimationController _introController = AnimationController(
    vsync: this,
    duration: LoginIntroTimeline.totalDuration,
  );
  final BlizzardController _blizzard = BlizzardController();
  late final AnimationController _blizzardAnimation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  bool _introStarted = false;

  bool _isRegister = false;
  bool _obscure = true;
  bool _submitting = false;

  late final Animation<double> _headerAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.header,
  );
  late final Animation<double> _cardAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.card,
  );
  late final Animation<double> _logoAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.logo,
  );
  late final Animation<double> _haloFirstAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.haloFirst,
  );
  late final Animation<double> _haloSecondAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.haloSecond,
  );
  late final Animation<double> _titleAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.title,
  );
  late final Animation<double> _subtitleAnim = CurvedAnimation(
    parent: _introController,
    curve: LoginIntroTimeline.subtitle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _introStarted = true;
      _introController.value = 1.0;
      _blizzardAnimation.stop();
      _blizzardAnimation.value = 0.32;
    } else {
      if (!_blizzardAnimation.isAnimating) _blizzardAnimation.repeat();
      if (!_introStarted) {
        _introStarted = true;
        _introController.forward();
      }
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _blizzardAnimation.dispose();
    _blizzard.dispose();
    _storeCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    try {
      if (_isRegister) {
        final res = await widget.authRepo.signUp(
          storeName: _storeCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
        if (!mounted) return;
        if (res.session == null) {
          _showSnack(
            'Akun dibuat! Cek email kamu untuk konfirmasi lalu silakan masuk.',
          );
          setState(() => _isRegister = false);
        }
      } else {
        await widget.authRepo.signIn(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }
    } catch (e) {
      if (mounted) _showSnack(friendlyError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Masukkan email kamu terlebih dahulu di kolom Email.');
      return;
    }
    try {
      await widget.authRepo.resetPassword(email);
      if (mounted) {
        _showSnack('Tautan reset password dikirim ke $email.');
      }
    } catch (e) {
      if (mounted) _showSnack(friendlyError(e));
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  InputDecoration _fieldDecoration(
    AppPalette palette, {
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder borderWith(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(color: color, width: 1.5),
    );

    return InputDecoration(
      filled: true,
      fillColor: palette.surfaceLowest,
      constraints: const BoxConstraints(minHeight: 48),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      hintText: hintText,
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      border: borderWith(palette.outlineVariant),
      enabledBorder: borderWith(palette.outlineVariant),
      focusedBorder: borderWith(palette.primary),
      errorBorder: borderWith(palette.error),
      focusedErrorBorder: borderWith(palette.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom + 24;
    final switchDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 250);

    final overlayStyle = SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: BlizzardBackdrop(
                config: _blizzard,
                animation: _blizzardAnimation,
              ),
            ),
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: bottomPad),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _OverlapColumn(
                    overlap: 36,
                    top: _buildHeader(context, palette, disableAnimations),
                    bottom: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageMargin,
                          ),
                          child: _buildAnimatedCard(
                            context,
                            palette: palette,
                            disableAnimations: disableAnimations,
                            switchDuration: switchDuration,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageMargin,
                          ),
                          child: LiquidGlass(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(999),
                            ),
                            blur: 12,
                            frost: 0.3,
                            sheenAlpha: 0.14,
                            fillOpacity: 0.7,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: palette.secondary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Aplikasi order dan penyimpan data stok',
                                    style: AppText.labelMd(context),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppPalette palette,
    bool disableAnimations,
  ) {
    final topPad = MediaQuery.paddingOf(context).top;

    final headerContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 232),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          topPad + 20,
          AppSpacing.pageMargin,
          54,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildAnimatedLogo(palette, disableAnimations),
            const SizedBox(height: AppSpacing.md),
            _buildAnimatedTitle(context, palette, disableAnimations),
            const SizedBox(height: AppSpacing.xs),
            _buildAnimatedSubtitle(context, palette, disableAnimations),
          ],
        ),
      ),
    );

    return RepaintBoundary(
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _headerAnim,
              builder: (context, child) {
                final t = disableAnimations
                    ? 1.0
                    : _headerAnim.value.clamp(0.0, 1.0);
                return Align(
                  alignment: Alignment.topCenter,
                  child: FractionallySizedBox(
                    widthFactor: 1.0,
                    heightFactor: 0.7 + 0.3 * t,
                    child: child,
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        palette.loginHeaderStart,
                        palette.loginHeaderEnd,
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -120,
                        right: -100,
                        width: 400,
                        height: 400,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  palette.loginHeaderGlow,
                                  palette.loginHeaderGlow.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(child: headerContent),
        ],
      ),
    );
  }

  Widget _buildAnimatedLogo(AppPalette palette, bool disableAnimations) {
    final logoButton = FrostLogoButton(
      size: 64,
      iconSize: 32,
      borderRadius: 18,
      borderColor: palette.headerOn.withValues(alpha: 0.12),
    );

    if (disableAnimations) return logoButton;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([_haloFirstAnim, _haloSecondAnim]),
          builder: (context, _) {
            return CustomPaint(
              size: const Size(64, 64),
              painter: _LogoHaloRingsPainter(
                firstProgress: _haloFirstAnim.value,
                secondProgress: _haloSecondAnim.value,
                color: palette.headerOn,
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _logoAnim,
          builder: (context, child) {
            final t = _logoAnim.value;
            final angle = (-12 * math.pi / 180) * (1.0 - t);
            final scale = 0.8 + 0.2 * t;
            final dy = -16.0 * (1.0 - t);
            return Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(
                scale: scale,
                child: Transform.rotate(angle: angle, child: child),
              ),
            );
          },
          child: logoButton,
        ),
      ],
    );
  }

  Widget _buildAnimatedTitle(
    BuildContext context,
    AppPalette palette,
    bool disableAnimations,
  ) {
    final text = Text(
      AppInfo.appName,
      style: AppText.displayMobile(context, color: palette.headerOn),
      textAlign: TextAlign.center,
    );

    if (disableAnimations) return text;

    return AnimatedBuilder(
      animation: _titleAnim,
      builder: (context, child) {
        final t = _titleAnim.value.clamp(0.0, 1.0);
        final sigma = 6.0 * (1.0 - t);
        return Transform.translate(
          offset: Offset(0, 8.0 * (1.0 - t)),
          child: Opacity(
            opacity: t,
            child: _maybeBlur(sigma: sigma, child: child!),
          ),
        );
      },
      child: text,
    );
  }

  Widget _buildAnimatedSubtitle(
    BuildContext context,
    AppPalette palette,
    bool disableAnimations,
  ) {
    final text = Text(
      'Kelola stok, rekap order, dan jadwal restock',
      style: AppText.bodyMd(context, color: palette.headerOnMuted),
      textAlign: TextAlign.center,
    );

    if (disableAnimations) return text;

    return AnimatedBuilder(
      animation: _subtitleAnim,
      builder: (context, child) {
        final t = _subtitleAnim.value.clamp(0.0, 1.0);
        final sigma = 3.0 * (1.0 - t);
        final blurred = _maybeBlur(sigma: sigma, child: child!);
        final revealed = t >= 1.0
            ? blurred
            : ClipRect(
                clipper: _HorizontalRevealClipper(t),
                child: blurred,
              );
        return Opacity(opacity: t, child: revealed);
      },
      child: text,
    );
  }

  Widget _maybeBlur({required double sigma, required Widget child}) {
    if (sigma < 0.1) return child;
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: child,
    );
  }

  Widget _buildAnimatedCard(
    BuildContext context, {
    required AppPalette palette,
    required bool disableAnimations,
    required Duration switchDuration,
  }) {
    final card = LiquidGlass(
      borderRadius: const BorderRadius.all(Radius.circular(28)),
      blur: 24,
      frost: _blizzard.frost,
      sheenAlpha: 0.22,
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: AnimatedSize(
          duration: switchDuration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: AnimatedSwitcher(
                  duration: switchDuration,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  ),
                  child: Text(
                    _isRegister ? 'Daftar Akun Penjual' : 'Masuk Akun Penjual',
                    key: ValueKey(_isRegister),
                    style: AppText.headlineMd(context),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: switchDuration,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SizeTransition(
                    sizeFactor: anim,
                    axisAlignment: -1.0,
                    child: child,
                  ),
                ),
                child: _isRegister
                    ? Column(
                        key: const ValueKey('store-field'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Nama Toko', style: AppText.labelLg(context)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _storeCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: _fieldDecoration(
                              palette,
                              hintText: 'Contoh: Dapur Beku Bu Sari',
                              prefixIcon: Icons.storefront_outlined,
                            ),
                            validator: (v) {
                              if (!_isRegister) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Nama toko wajib diisi';
                              }
                              return ContentFilter.validateCustomerFacingText(
                                v,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      )
                    : const SizedBox.shrink(key: ValueKey('no-store-field')),
              ),
              Text('Email', style: AppText.labelLg(context)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(
                  palette,
                  hintText: 'nama@email.com',
                  prefixIcon: Icons.mail_outline,
                ),
                validator: (v) {
                  if (v == null || !v.trim().contains('@')) {
                    return 'Masukkan email yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text('Password', style: AppText.labelLg(context)),
                  ),
                  AnimatedSwitcher(
                    duration: switchDuration,
                    child: !_isRegister
                        ? TextButton(
                            key: const ValueKey('forgot-btn'),
                            style: TextButton.styleFrom(
                              foregroundColor: palette.secondary,
                              textStyle: AppText.labelLg(context),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: const Size(0, 44),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _submitting ? null : _forgotPassword,
                            child: const Text('Lupa Password?'),
                          )
                        : const SizedBox.shrink(key: ValueKey('no-forgot-btn')),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: _fieldDecoration(
                  palette,
                  hintText: _isRegister
                      ? 'Minimal 6 karakter'
                      : 'Masukkan password',
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length < 6) {
                    return 'Password minimal 6 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: [
                    BoxShadow(
                      color: palette.loginCardShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                  ),
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.onSurfaceVariant,
                          ),
                        )
                      : Icon(
                          _isRegister ? Icons.person_add_outlined : Icons.login,
                        ),
                  label: Text(
                    _isRegister ? 'Daftar Akun Penjual' : 'Masuk Saja',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: switchDuration,
                child: Wrap(
                  key: ValueKey(_isRegister),
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _isRegister
                          ? 'Sudah punya akun penjual? '
                          : 'Belum membuat akun penjual? ',
                      style: AppText.bodyMd(context),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: palette.secondary,
                        textStyle: AppText.labelLg(
                          context,
                        ).copyWith(fontWeight: FontWeight.w700),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 44),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _isRegister = !_isRegister),
                      child: Text(
                        _isRegister ? 'Masuk di sini' : 'Buat di sini',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (disableAnimations) return card;

    return AnimatedBuilder(
      animation: _cardAnim,
      builder: (context, child) {
        final t = _cardAnim.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 40.0 * (1.0 - t)),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}

class _LogoHaloRingsPainter extends CustomPainter {
  const _LogoHaloRingsPainter({
    required this.firstProgress,
    required this.secondProgress,
    required this.color,
  });

  final double firstProgress;
  final double secondProgress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    _paintRing(canvas, center, firstProgress);
    _paintRing(canvas, center, secondProgress);
  }

  void _paintRing(Canvas canvas, Offset center, double progress) {
    if (progress <= 0.0 || progress >= 1.0) return;
    final scale = 1.0 + 0.6 * progress;
    final opacity = 0.35 * (1.0 - progress);
    final side = 64.0 * scale;
    final radius = 18.0 * scale;
    final rect = Rect.fromCenter(center: center, width: side, height: side);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LogoHaloRingsPainter oldDelegate) {
    return oldDelegate.firstProgress != firstProgress ||
        oldDelegate.secondProgress != secondProgress ||
        oldDelegate.color != color;
  }
}

class _HorizontalRevealClipper extends CustomClipper<Rect> {
  const _HorizontalRevealClipper(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(
      0,
      -16,
      size.width * progress.clamp(0.0, 1.0),
      size.height + 16,
    );
  }

  @override
  bool shouldReclip(covariant _HorizontalRevealClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}

/// Menumpuk dua widget secara vertikal dengan bagian atas widget bawah
/// menimpa bagian bawah widget atas sebesar [overlap] tanpa menyisakan celah.
class _OverlapColumn extends MultiChildRenderObjectWidget {
  _OverlapColumn({
    required this.overlap,
    required Widget top,
    required Widget bottom,
  }) : super(children: [top, bottom]);

  final double overlap;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderOverlapColumn(overlap: overlap);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderOverlapColumn renderObject,
  ) {
    renderObject.overlap = overlap;
  }
}

class _OverlapParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderOverlapColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _OverlapParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _OverlapParentData> {
  _RenderOverlapColumn({required double overlap}) : _overlap = overlap;

  double _overlap;
  double get overlap => _overlap;
  set overlap(double value) {
    if (_overlap == value) return;
    _overlap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _OverlapParentData) {
      child.parentData = _OverlapParentData();
    }
  }

  @override
  void performLayout() {
    final top = firstChild;
    final bottom = top != null ? childAfter(top) : null;
    if (top == null || bottom == null) {
      size = constraints.smallest;
      return;
    }

    final childConstraints = constraints.hasBoundedWidth
        ? BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            minHeight: 0,
            maxHeight: constraints.maxHeight,
          )
        : constraints.loosen();
    top.layout(childConstraints, parentUsesSize: true);
    bottom.layout(childConstraints, parentUsesSize: true);

    final topData = top.parentData! as _OverlapParentData;
    final bottomData = bottom.parentData! as _OverlapParentData;

    final bottomY = math.max(0.0, top.size.height - _overlap);
    topData.offset = Offset.zero;
    bottomData.offset = Offset(0, bottomY);

    final width = constraints.constrainWidth(
      math.max(top.size.width, bottom.size.width),
    );
    final height = constraints.constrainHeight(
      math.max(top.size.height, bottomY + bottom.size.height),
    );
    size = Size(width, height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }
}
