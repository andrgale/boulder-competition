import 'dart:async';

import 'package:boulder_competition/config/app_mode.dart';
import 'package:boulder_competition/core/models/client_config.dart';
import 'package:boulder_competition/core/pages/activation_screen.dart';
import 'package:boulder_competition/core/routing/app_router.dart';
import 'package:boulder_competition/core/services/app_lock_controller.dart';
import 'package:boulder_competition/core/services/biometric_service.dart';
import 'package:boulder_competition/core/services/central_config_service.dart';
import 'package:boulder_competition/core/services/client_config_store.dart';
import 'package:boulder_competition/core/services/locale_override_controller.dart';
import 'package:boulder_competition/core/services/test_environment.dart';
import 'package:boulder_competition/core/services/theme_mode_controller.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/shared/widgets/app_lock_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final bootstrapAppKey = GlobalKey<BootstrapAppState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocaleOverrideController.restore();
  await ThemeModeController.restore();
  runApp(BootstrapApp(key: bootstrapAppKey));
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => BootstrapAppState();
}

class BootstrapAppState extends State<BootstrapApp> {
  bool _loading = true;
  bool _ready = false;
  String? _error;

  /// true dopo il primo Supabase.initialize riuscito. Serve per chiudere
  /// il vecchio client prima di collegarsi a un altro progetto (reset
  /// configurazione cliente): Supabase.initialize, se l'istanza è già
  /// inizializzata, non fa nulla e resterebbe sul DB precedente.
  bool _supabaseInitialized = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final cached = await ClientConfigStore.load();
      if (cached != null) {
        try {
          await _initSupabase(cached);
        } catch (_) {
          await ClientConfigStore.clear();
          rethrow;
        }
        if (!mounted) return;
        setState(() {
          _ready = true;
          _loading = false;
        });
        return;
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Impossibile caricare la configurazione salvata: $error';
      });
    }
  }

  Future<void> _initSupabase(ClientConfig config) async {
    if (_supabaseInitialized) {
      // Reset configurazione cliente: chiude il client del progetto
      // precedente. Si fa qui (e non in resetToActivation) perché a questo
      // punto le pagine dell'app sono già smontate e nessuno lo usa più.
      await Supabase.instance.dispose();
      _supabaseInitialized = false;
    }
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
    _supabaseInitialized = true;
    // Banner "Ambiente di test" (clienti.fl_test).
    testEnvironmentNotifier.value = config.flTest;
    // Tema predefinito del team: non blocca l'avvio.
    unawaited(ThemeModeController.loadTeamDefault());
  }

  Future<void> _onActivate(String clientId, String password) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final config = await CentralConfigService.authenticate(
        clientId: clientId,
        password: password,
      );
      await ClientConfigStore.save(config);
      try {
        await _initSupabase(config);
      } catch (_) {
        await ClientConfigStore.clear();
        rethrow;
      }
      if (!mounted) return;
      setState(() {
        _ready = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Attivazione non riuscita: $error';
        _loading = false;
      });
    }
  }

  Future<void> resetToActivation() async {
    await Supabase.instance.client.auth.signOut().catchError((_) {});
    await ClientConfigStore.clear();
    // Sblocco con biometria: valeva per il cliente precedente.
    await BiometricService.instance.clearAll();
    testEnvironmentNotifier.value = false;
    if (!mounted) return;
    setState(() {
      _ready = false;
      _loading = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.light(
            primary: Color(0xFF2878B5),
            surface: Color(0xFFEFF6FC),
          ),
          scaffoldBackgroundColor: Color(0xFFEFF6FC),
        ),
        darkTheme: AdminTheme.dark(),
        themeMode: themeModeNotifier.value,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    if (!_ready) {
      return MaterialApp(
        theme: AdminTheme.light(),
        darkTheme: AdminTheme.dark(),
        themeMode: themeModeNotifier.value,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: const [Locale('it'), Locale('en')],
        home: ActivationScreen(onSubmit: _onActivate, error: _error),
      );
    }

    AppConfig.mode = AppMode.admin;
    AppConfig.mostraCampo = true;
    return const AdminApp();
  }
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  /// Blocco dopo 10 minuti di inattività (sblocco con Touch ID, Windows
  /// Hello o password). Più lungo dell'app soci: il gestionale resta
  /// spesso aperto sul tavolo (es. iscrizioni durante una gara).
  static const _lockTimeout = Duration(minutes: 10);

  @override
  void initState() {
    super.initState();
    final appLock = AppLockController.instance;
    appLock.onSignedOutWhileLocked = () => appRouter.go('/login');
    unawaited(appLock.start(timeout: _lockTimeout));
  }

  @override
  void dispose() {
    AppLockController.instance.stop();
    super.dispose();
  }

  /// "Esci dall'account" dalla schermata di blocco: stesso logout del
  /// menu profilo (disattiva anche lo sblocco con biometria).
  Future<void> _logoutFromLock() async {
    await BiometricService.instance.disable();
    await Supabase.instance.client.auth.signOut();
    appRouter.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, themeMode, _) => ValueListenableBuilder<Locale?>(
      valueListenable: localeOverrideNotifier,
      builder: (context, overrideLocale, _) {
        return MaterialApp.router(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          locale: overrideLocale,
          supportedLocales: const [Locale('it', 'IT'), Locale('en', 'EN')],
          debugShowCheckedModeBanner: false,
          routerConfig: appRouter,
          title: 'Boulder Admin',
          theme: AdminTheme.light(),
          darkTheme: AdminTheme.dark(),
          themeMode: themeMode,
          builder: (context, child) => AppLockGate(
            onLogout: _logoutFromLock,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      ),
    );
  }
}
