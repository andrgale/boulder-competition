import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Blocco dell'app dopo un periodo di inattività.
///
/// Il blocco è solo locale: la sessione Supabase resta valida e non viene
/// fatto alcun logout. Per sbloccare servono la biometria (se attivata) o
/// la password ([AppLockGate]). Il logout vero resta quello del menu
/// Account, oppure la scadenza/revoca della sessione da parte di Supabase.
///
/// Attività = tocco, scroll o tasto premuto. L'ultima attività viene
/// salvata anche sul dispositivo, così chiudere e riaprire l'app non
/// aggira il blocco.
class AppLockController extends ChangeNotifier {
  AppLockController._();

  static final AppLockController instance = AppLockController._();

  /// Tempo di inattività dopo cui l'app si blocca: lo decide ogni app in
  /// [start] (soci 5 minuti, gestionale desktop 10).
  Duration get timeout => _timeout;
  Duration _timeout = const Duration(minutes: 5);

  /// Quanto prima del blocco mostrare l'avviso.
  static const warningBefore = Duration(seconds: 30);

  static const _lastActiveKey = 'app_lock.last_active_ms';
  static const _checkInterval = Duration(seconds: 5);
  static const _persistEvery = Duration(seconds: 30);

  bool _locked = false;
  bool _started = false;
  bool _warningShown = false;
  DateTime _lastActivity = DateTime.now();
  DateTime? _persistedActivity;

  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<AuthState>? _authSubscription;

  /// Chiamate dall'esterno (es. per mostrare/nascondere l'avviso).
  VoidCallback? onWarning;
  VoidCallback? onWarningCancelled;

  /// Chiamata quando la sessione termina mentre l'app era bloccata.
  VoidCallback? onSignedOutWhileLocked;

  bool get isLocked => _locked;

  bool get _hasSession =>
      Supabase.instance.client.auth.currentSession != null;

  /// Avvio (MemberApp / AdminApp initState). Se l'ultima attività salvata è più
  /// vecchia del timeout l'app parte già bloccata.
  Future<void> start({required Duration timeout}) async {
    if (_started) return;
    _started = true;
    _timeout = timeout;

    final prefs = await SharedPreferences.getInstance();
    if (!_started) return; // stop() chiamato nel frattempo
    final storedMs = prefs.getInt(_lastActiveKey);
    if (storedMs != null && _hasSession) {
      final stored = DateTime.fromMillisecondsSinceEpoch(storedMs);
      if (DateTime.now().difference(stored) >= timeout) {
        _setLocked(true);
      }
    }
    _lastActivity = DateTime.now();

    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      _onAuthChange,
      // rinnovo sessione fallito (es. offline): non riguarda il blocco
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('AppLock, evento sessione con errore: $error');
      },
    );
    _lifecycle = AppLifecycleListener(
      onResume: _checkTimeout,
      onHide: _persistActivity,
      onPause: _persistActivity,
      onDetach: _persistActivity,
    );
    HardwareKeyboard.instance.addHandler(_onKey);
    _timer = Timer.periodic(_checkInterval, (_) {
      _checkTimeout();
      // a intervalli: sul desktop anche il mouse conta come attività e non
      // serve riscrivere le preferenze ogni pochi secondi
      final persisted = _persistedActivity;
      if (persisted == null ||
          _lastActivity.difference(persisted) >= _persistEvery) {
        unawaited(_persistActivity());
      }
    });
  }

  /// Arresto (dispose dell'app, es. reset configurazione cliente).
  void stop() {
    if (!_started) return;
    _started = false;
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
    _authSubscription?.cancel();
    _authSubscription = null;
    HardwareKeyboard.instance.removeHandler(_onKey);
    _warningShown = false;
    _locked = false;
  }

  /// Da chiamare a ogni interazione dell'utente.
  void registerActivity() {
    _lastActivity = DateTime.now();
    if (_warningShown) {
      _warningShown = false;
      onWarningCancelled?.call();
    }
  }

  /// Sblocco riuscito (biometria o password).
  void unlock() {
    registerActivity();
    _setLocked(false);
    unawaited(_persistActivity());
  }

  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent) registerActivity();
    return false; // non consuma il tasto
  }

  void _onAuthChange(AuthState state) {
    switch (state.event) {
      case AuthChangeEvent.signedIn:
        // login o sblocco con password
        unlock();
      case AuthChangeEvent.signedOut:
        final wasLocked = _locked;
        _setLocked(false);
        if (wasLocked) onSignedOutWhileLocked?.call();
      default:
        break;
    }
  }

  void _checkTimeout() {
    if (!_started || _locked) return;
    if (!_hasSession) {
      registerActivity();
      return;
    }
    final idle = DateTime.now().difference(_lastActivity);
    if (idle >= timeout) {
      if (_warningShown) {
        _warningShown = false;
        onWarningCancelled?.call();
      }
      _setLocked(true);
      unawaited(_persistActivity());
    } else if (!_warningShown && idle >= timeout - warningBefore) {
      _warningShown = true;
      onWarning?.call();
    }
  }

  Future<void> _persistActivity() async {
    if (_persistedActivity == _lastActivity) return;
    _persistedActivity = _lastActivity;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastActiveKey,
        _lastActivity.millisecondsSinceEpoch,
      );
    } catch (error) {
      debugPrint('Salvataggio ultima attività non riuscito: $error');
    }
  }

  void _setLocked(bool value) {
    if (_locked == value) return;
    _locked = value;
    notifyListeners();
  }
}
