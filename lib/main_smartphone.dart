//import 'dart:io';
import 'dart:async';

import 'package:boulder_competition/core/models/client_config.dart';
import 'package:boulder_competition/core/pages/activation_screen.dart';
import 'package:boulder_competition/core/services/central_config_service.dart';
import 'package:boulder_competition/core/services/client_config_store.dart';
import 'package:boulder_competition/core/services/test_environment.dart';
import 'package:boulder_competition/shared/widgets/test_environment_badge.dart';
import 'package:boulder_competition/features/notifiche/pages/foreground_push_banner.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/services/locale_override_controller.dart';
import 'core/services/theme_mode_controller.dart';
import 'core/ui/app_theme.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/app_lock_controller.dart';
import 'core/services/biometric_service.dart';
import 'shared/widgets/app_lock_gate.dart';
import 'core/services/firebase_web_config.dart';
import 'core/services/web_install/web_install_service.dart';
import 'core/services/app_update/app_update_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'config/app_mode.dart';
import 'core/routing/app_router.dart';

// Chiave globale per poter richiamare il reset da qualunque punto dell'app
// (es. dalla pagina Account dell'app atleti) senza
// passare callback attraverso tutto l'albero.
final bootstrapAppKey = GlobalKey<BootstrapAppState>();
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocaleOverrideController.restore();
  await ThemeModeController.restore();
  AppConfig.mode = AppMode.athlete;
  AppConfig.mostraCampo = true;
  runApp(BootstrapApp(key: bootstrapAppKey));
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => BootstrapAppState();
}

// Nota: non privata (niente underscore) per poterla referenziare
// tramite GlobalKey<BootstrapAppState> da altri file.
class BootstrapAppState extends State<BootstrapApp> {
  bool _loading = true;
  bool _ready = false;
  bool _supabaseInitialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final cached = await ClientConfigStore.load();
      if (cached != null) {
        await _initSupabase(cached);
        if (!mounted) return;
        setState(() {
          _ready = true;
          _loading = false;
        });
        return;
      }
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _initSupabase(ClientConfig cfg) async {
    if (_supabaseInitialized) {
      // Reset configurazione cliente: Supabase.initialize su un'istanza già
      // inizializzata non fa nulla e resterebbe sul progetto precedente,
      // quindi chiude prima il vecchio client. Si fa qui (e non in
      // resetToActivation) perché a questo punto le pagine dell'app sono
      // già smontate e nessuno lo usa più.
      await Supabase.instance.dispose();
      _supabaseInitialized = false;
    }
    await Supabase.initialize(
      url: cfg.supabaseUrl,
      publishableKey: cfg.supabaseAnonKey,
    );
    _supabaseInitialized = true;
    testEnvironmentNotifier.value = cfg.flTest;
    // Tema predefinito del team: non blocca l'avvio.
    unawaited(ThemeModeController.loadTeamDefault());
  }

  Future<void> _onActivate(String clientId, String password) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cfg = await CentralConfigService.authenticate(
        clientId: clientId,
        password: password,
      );
      await ClientConfigStore.save(cfg);
      await _initSupabase(cfg);
      AppConfig.mode = AppMode.athlete;
      AppConfig.mostraCampo = true;
      if (!mounted) return;
      setState(() {
        _ready = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // usa la stringa localizzata per l'errore
      final l10n = AppLocalizations.of(context);
      setState(() {
        _error =
            l10n?.athleteMessageCustom1 ??
            'Attivazione fallita: credenziali non valide';
        _loading = false;
      });
    }
  }

  /// Scollega il dispositivo dal progetto e torna alla schermata di attivazione.
  Future<void> resetToActivation() async {
    await PushNotificationService.instance.unregisterCurrentDevice();
    await Supabase.instance.client.auth.signOut().catchError((_) {});
    // Il servizio push ascolta gli eventi di login del client Supabase:
    // lo fermiamo così, alla riattivazione, AthleteApp lo riavvia
    // agganciandolo al client del nuovo progetto.
    await PushNotificationService.instance.dispose();
    await ClientConfigStore.clear();
    // Sblocco con biometria: valeva per il cliente precedente.
    await BiometricService.instance.clearAll();
    testEnvironmentNotifier.value = false;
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
        theme: MemberTheme.light(),
        darkTheme: MemberTheme.dark(),
        themeMode: themeModeNotifier.value,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    if (!_ready) {
      // MaterialApp con delegati di localizzazione così ActivationScreen
      // e i messaggi d'errore possono usare AppLocalizations.
      return MaterialApp(
        theme: MemberTheme.light(),
        darkTheme: MemberTheme.dark(),
        themeMode: themeModeNotifier.value,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('it'), Locale('en')],
        home: ActivationScreen(onSubmit: _onActivate, error: _error),
      );
    }

    return const AthleteApp();
  }
}

class AthleteApp extends StatefulWidget {
  const AthleteApp({super.key});

  @override
  State<AthleteApp> createState() => _AthleteAppState();
}

class _AthleteAppState extends State<AthleteApp> {
  /// Web: ascolta login/logout per mostrare l'invito alle notifiche
  /// solo a utente collegato (una volta per sessione).
  StreamSubscription<AuthState>? _webPushAuthSubscription;
  bool _webPushOffered = false;

  /// true se le push sono partite (sul web: browser che le supporta).
  bool _pushStarted = false;

  @override
  void initState() {
    super.initState();
    // Blocco dopo 5 minuti di inattività (sblocco con biometria o password).
    final appLock = AppLockController.instance;
    appLock.onSignedOutWhileLocked = () => appRouter.go('/athlete-login');
    unawaited(appLock.start(timeout: const Duration(minutes: 5)));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _startPushNotifications();
      // Web: inviti (installazione e notifiche) dopo il login, anche se le
      // push non sono supportate (es. iPhone con l'app non installata).
      if (kIsWeb && mounted) _listenForWebLogin();
    });
    // Web: avviso quando è stata pubblicata una nuova versione dell'app.
    if (kIsWeb) {
      unawaited(
        AppUpdateService.instance.start(onUpdateAvailable: _showAppUpdate),
      );
    }
  }

  @override
  void dispose() {
    AppLockController.instance.stop();
    _webPushAuthSubscription?.cancel();
    AppUpdateService.instance.stop();
    super.dispose();
  }

  /// Web: nuova versione pubblicata. L'avviso resta finché il socio non
  /// tocca "Aggiorna", che ricarica l'app con l'ultima versione.
  void _showAppUpdate() {
    final messengerContext = rootScaffoldMessengerKey.currentContext;
    if (messengerContext == null || !messengerContext.mounted) return;
    final l10n = AppLocalizations.of(messengerContext)!;
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(l10n.memberAppUpdateAvailable),
        duration: const Duration(days: 1),
        action: SnackBarAction(
          label: l10n.memberAppUpdateAction,
          onPressed: AppUpdateService.instance.reload,
        ),
      ),
    );
  }

  /// "Esci dall'account" dalla schermata di blocco: stesso logout del
  /// menu Account (disattiva anche lo sblocco con biometria).
  Future<void> _logoutFromLock() async {
    await PushNotificationService.instance.unregisterCurrentDevice();
    await BiometricService.instance.disable();
    await Supabase.instance.client.auth.signOut();
    appRouter.go('/athlete-login');
  }

  Future<void> _startPushNotifications() async {
    // Web: senza configurazione Firebase web (firebase_web_config.dart)
    // le push restano spente.
    if (kIsWeb && !FirebaseWebConfig.isConfigured) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: kIsWeb
              ? FirebaseWebConfig.options
              : DefaultFirebaseOptions.currentPlatform,
        );
      }
      await PushNotificationService.instance.start();
    } catch (error) {
      debugPrint('Inizializzazione notifiche push non riuscita: $error');
      // Sul web è normale su browser non supportati (es. Safari su iPhone
      // se l'app non è installata nella schermata Home): nessun messaggio.
      if (kIsWeb || !mounted) return;
      final messengerContext = rootScaffoldMessengerKey.currentContext;
      if (messengerContext == null || !messengerContext.mounted) return;
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              messengerContext,
            )!.memberMessageCustom49(error.toString()),
          ),
        ),
      );
      return;
    }
    _pushStarted = true;
  }

  /// Web: l'invito compare dopo il login (o all'avvio se la sessione è già
  /// attiva), così non scade mentre l'utente è ancora sulla pagina di login.
  void _listenForWebLogin() {
    _webPushAuthSubscription ??= Supabase.instance.client.auth.onAuthStateChange
        .listen((state) {
          if (state.event == AuthChangeEvent.signedOut) {
            _webPushOffered = false;
            // l'invito all'installazione non resta sulla pagina di login
            rootScaffoldMessengerKey.currentState?.hideCurrentMaterialBanner();
            return;
          }
          final loggedIn =
              state.session != null &&
              (state.event == AuthChangeEvent.signedIn ||
                  state.event == AuthChangeEvent.initialSession);
          if (!loggedIn || _webPushOffered) return;
          _webPushOffered = true;
          // dopo la navigazione alla home, non durante il cambio pagina
          Future.delayed(const Duration(seconds: 2), _offerWebExtras);
        });
  }

  Future<void> _offerWebExtras() async {
    if (!mounted) return;
    try {
      await _offerWebInstall();
    } catch (error) {
      debugPrint('Invito installazione non riuscito: $error');
    }
    if (_pushStarted && mounted) await _offerWebNotifications();
  }

  /// Web sul telefono: invito a installare l'app nella schermata Home.
  /// Android: pulsante che apre la finestra del browser. iPhone: istruzioni
  /// (Apple non permette di avviare l'installazione da codice).
  Future<void> _offerWebInstall() async {
    final install = WebInstallService.instance;
    final offer = await install.currentOffer();
    if (offer == WebInstallOffer.none || !mounted) return;
    final messenger = rootScaffoldMessengerKey.currentState;
    final messengerContext = rootScaffoldMessengerKey.currentContext;
    if (messenger == null ||
        messengerContext == null ||
        !messengerContext.mounted) {
      return;
    }
    final l10n = AppLocalizations.of(messengerContext)!;

    messenger.showMaterialBanner(
      MaterialBanner(
        leading: const Icon(Icons.install_mobile),
        content: Text(l10n.memberInstallBannerText),
        actions: [
          TextButton(
            onPressed: () {
              messenger.hideCurrentMaterialBanner();
              unawaited(install.snooze());
            },
            child: Text(l10n.memberInstallLater),
          ),
          FilledButton(
            onPressed: () async {
              messenger.hideCurrentMaterialBanner();
              if (offer == WebInstallOffer.iosInstructions) {
                await _showIosInstallSteps();
              } else {
                final result = await install.prompt();
                if (result != WebInstallResult.accepted) {
                  await install.snooze();
                }
              }
            },
            child: Text(
              offer == WebInstallOffer.iosInstructions
                  ? l10n.memberInstallHowTo
                  : l10n.memberInstallButton,
            ),
          ),
        ],
      ),
    );
  }

  /// iPhone: passaggi per aggiungere l'app alla schermata Home.
  Future<void> _showIosInstallSteps() async {
    final navigatorContext =
        appRouter.routerDelegate.navigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    final l10n = AppLocalizations.of(navigatorContext)!;

    Widget step(int number, IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 14, child: Text('$number')),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
          const SizedBox(width: 8),
          Icon(icon),
        ],
      ),
    );

    await showDialog<void>(
      context: navigatorContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.memberInstallIosTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            step(1, Icons.ios_share, l10n.memberInstallIosStep1),
            step(2, Icons.add_box_outlined, l10n.memberInstallIosStep2),
            step(
              3,
              Icons.notifications_active_outlined,
              l10n.memberInstallIosStep3,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.memberInstallIosOk),
          ),
        ],
      ),
    );
  }

  /// Web: il browser chiede il permesso solo dopo un tocco dell'utente,
  /// quindi si mostra un invito con il pulsante "Attiva".
  Future<void> _offerWebNotifications() async {
    final push = PushNotificationService.instance;
    if (!await push.needsWebPermission() || !mounted) return;
    final messengerContext = rootScaffoldMessengerKey.currentContext;
    if (messengerContext == null || !messengerContext.mounted) return;
    final l10n = AppLocalizations.of(messengerContext)!;
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(l10n.memberPushWebEnablePrompt),
        duration: const Duration(seconds: 15),
        action: SnackBarAction(
          label: l10n.memberPushWebEnableAction,
          onPressed: () async {
            try {
              await push.enableWebNotifications();
            } catch (error) {
              debugPrint('Attivazione notifiche web non riuscita: $error');
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, themeMode, _) => ValueListenableBuilder<Locale?>(
      valueListenable: localeOverrideNotifier,
      builder: (context, overrideLocale, _) {
        return MaterialApp.router(
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('it'), Locale('en')],
          locale: overrideLocale,
          debugShowCheckedModeBanner: false,
          routerConfig: appRouter,
          title: 'Boulder Competition',
          theme: MemberTheme.light(),
          darkTheme: MemberTheme.dark(),
          themeMode: themeMode,
          builder: (context, child) {
            // Blocco per inattività sopra tutto (anche sopra i banner
            // delle notifiche, che non devono comparire ad app bloccata).
            return AppLockGate(
              onLogout: _logoutFromLock,
              child: ForegroundPushBanner(
                scaffoldMessengerKey: rootScaffoldMessengerKey,
                // Striscia "Ambiente di test" (clienti.fl_test) su tutte le pagine
                child: TestEnvironmentStrip(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
        );
      },
      ),
    );
  }
}
