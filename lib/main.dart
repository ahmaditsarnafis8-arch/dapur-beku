import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_info.dart';
import 'core/config/env.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/dapur_beku_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/services/local_notification_service.dart';
import 'presentation/app_shell.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/widgets/auto_fit.dart';
import 'state/app_controller.dart';
import 'state/notification_controller.dart';
import 'state/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('id_ID');
  } catch (e) {
    debugPrint('Gagal inisialisasi format tanggal id_ID: $e');
  }

  final themeController = ThemeController();
  await themeController.load();

  if (!Env.isConfigured) {
    runApp(_MissingEnvApp(themeController: themeController));
    return;
  }

  try {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
  } catch (e) {
    debugPrint('Gagal inisialisasi Supabase: $e');
    runApp(_StartupErrorApp(themeController: themeController, message: '$e'));
    return;
  }

  runApp(DapurBekuApp(themeController: themeController));

  // Jalankan inisialisasi notifikasi setelah frame pertama agar tidak
  // pernah menghambat atau menggagalkan tampilan awal aplikasi.
  unawaited(NotificationService.init());
}

class DapurBekuApp extends StatefulWidget {
  const DapurBekuApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  State<DapurBekuApp> createState() => _DapurBekuAppState();
}

class _DapurBekuAppState extends State<DapurBekuApp> {
  late final AuthRepository _authRepo;
  late final DapurBekuRepository _repo;
  late final NotificationRepository _notifRepo;
  late final LocalNotificationService _localNotifications;
  AppController? _controller;
  NotificationController? _notificationController;
  final List<({Timer timer, AppController? app, NotificationController? notif})>
  _pendingDisposals = [];

  void _retireControllers() {
    final oldController = _controller;
    final oldNotif = _notificationController;
    _controller = null;
    _notificationController = null;
    if (oldController == null && oldNotif == null) return;

    // Tunda dispose agar AppShell yang sedang fade-out tidak error.
    late final ({Timer timer, AppController? app, NotificationController? notif})
    entry;
    final timer = Timer(const Duration(milliseconds: 400), () {
      _pendingDisposals.remove(entry);
      oldNotif?.dispose();
      oldController?.dispose();
    });
    entry = (timer: timer, app: oldController, notif: oldNotif);
    _pendingDisposals.add(entry);
  }

  @override
  void initState() {
    super.initState();
    final client = Supabase.instance.client;
    _authRepo = AuthRepository(client);
    _repo = DapurBekuRepository(client);
    _notifRepo = NotificationRepository(client);
    _localNotifications = LocalNotificationService();
    final user = _authRepo.currentUser;
    if (user != null) {
      _controller = AppController(authRepo: _authRepo, repo: _repo);
      _notificationController = NotificationController(
        repo: _notifRepo,
        localNotifications: _localNotifications,
        userId: user.id,
      );
    }
  }

  @override
  void dispose() {
    for (final entry in _pendingDisposals) {
      entry.timer.cancel();
      entry.notif?.dispose();
      entry.app?.dispose();
    }
    _pendingDisposals.clear();
    _notificationController?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        return MaterialApp(
          title: AppInfo.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.themeController.mode,
          builder: (context, child) =>
              AutoFit(child: child ?? const SizedBox.shrink()),
          home: StreamBuilder<AuthState>(
            stream: _authRepo.onAuthStateChange,
            builder: (context, snapshot) {
              final disableAnimations = MediaQuery.disableAnimationsOf(context);
              final session =
                  snapshot.data?.session ??
                  Supabase.instance.client.auth.currentSession;
              final Widget nextChild;
              if (session == null) {
                if (_controller != null || _notificationController != null) {
                  _retireControllers();
                }
                nextChild = LoginScreen(
                  key: const ValueKey('auth_login'),
                  authRepo: _authRepo,
                );
              } else {
                if (_notificationController != null &&
                    _notificationController!.userId != session.user.id) {
                  _retireControllers();
                }

                _controller ??= AppController(authRepo: _authRepo, repo: _repo);
                _notificationController ??= NotificationController(
                  repo: _notifRepo,
                  localNotifications: _localNotifications,
                  userId: session.user.id,
                );
                nextChild = AppShell(
                  key: ValueKey('auth_shell_${session.user.id}'),
                  controller: _controller!,
                  notificationController: _notificationController!,
                  themeController: widget.themeController,
                );
              }

              return AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  if (disableAnimations) return child;
                  final scale = Tween<double>(
                    begin: 0.985,
                    end: 1.0,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: scale, child: child),
                  );
                },
                child: nextChild,
              );
            },
          ),
        );
      },
    );
  }
}

class _MissingEnvApp extends StatelessWidget {
  const _MissingEnvApp({required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: AppInfo.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          home: const _MissingEnvView(),
        );
      },
    );
  }
}

class _MissingEnvView extends StatelessWidget {
  const _MissingEnvView();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.settings_outlined,
                  size: 48,
                  color: context.palette.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Konfigurasi Supabase Belum Diisi',
                  style: AppText.headlineMd(context),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Salin env.json.example menjadi env.json lalu jalankan:\n'
                  'flutter run --dart-define-from-file=env.json',
                  style: AppText.bodyMd(context),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({
    required this.themeController,
    required this.message,
  });

  final ThemeController themeController;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: AppInfo.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: ctx.palette.error,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Gagal Memulai Aplikasi',
                        style: AppText.headlineMd(ctx),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        message,
                        style: AppText.bodyMd(ctx),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
