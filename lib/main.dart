import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/dapur_beku_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/services/local_notification_service.dart';
import 'presentation/app_shell.dart';
import 'presentation/screens/login_screen.dart';
import 'state/app_controller.dart';
import 'state/notification_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await NotificationService.init();

  if (!Env.isConfigured) {
    runApp(const _MissingEnvApp());
    return;
  }

  await Supabase.initialize(url: Env.supabaseUrl, anonKey: Env.supabaseAnonKey);

  runApp(const DapurBekuApp());
}

class DapurBekuApp extends StatefulWidget {
  const DapurBekuApp({super.key});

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
    _notificationController?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dapur Beku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: StreamBuilder<AuthState>(
        stream: _authRepo.onAuthStateChange,
        builder: (context, snapshot) {
          final session =
              snapshot.data?.session ??
              Supabase.instance.client.auth.currentSession;
          if (session == null) {
            _notificationController?.dispose();
            _notificationController = null;
            _controller?.dispose();
            _controller = null;
            return LoginScreen(authRepo: _authRepo);
          }

          if (_notificationController != null &&
              _notificationController!.userId != session.user.id) {
            _notificationController?.dispose();
            _notificationController = null;
            _controller?.dispose();
            _controller = null;
          }

          _controller ??= AppController(authRepo: _authRepo, repo: _repo);
          _notificationController ??= NotificationController(
            repo: _notifRepo,
            localNotifications: _localNotifications,
            userId: session.user.id,
          );
          return AppShell(
            controller: _controller!,
            notificationController: _notificationController!,
          );
        },
      ),
    );
  }
}

class _MissingEnvApp extends StatelessWidget {
  const _MissingEnvApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.settings_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Konfigurasi Supabase Belum Diisi',
                  style: AppText.headlineMd(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Salin env.json.example menjadi env.json lalu jalankan:\n'
                  'flutter run --dart-define-from-file=env.json',
                  style: AppText.bodyMd(),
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
