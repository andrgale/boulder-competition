import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, kReleaseMode;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'app_reload_stub.dart'
    if (dart.library.js_interop) 'app_reload_web.dart'
    as platform;

/// Versione web: avvisa quando su Cloudflare è stata pubblicata una nuova
/// versione dell'app mentre questa era già aperta.
///
/// Un'app Flutter web scarica il codice (main.dart.js) solo all'avvio, e
/// l'app installata nella Home dell'iPhone spesso viene solo "risvegliata"
/// senza ripartire. Il servizio confronta l'impronta di main.dart.js (ETag
/// di Cloudflare, che cambia a ogni build diversa) letta all'avvio con quella
/// pubblicata, quando l'app torna in primo piano e ogni [checkInterval].
/// Non serve aggiornare la versione in pubspec.yaml.
class AppUpdateService with WidgetsBindingObserver {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();

  /// Controllo periodico con l'app aperta a lungo in primo piano.
  static const checkInterval = Duration(minutes: 30);

  /// Intervallo minimo tra due controlli (ritorni in primo piano ravvicinati).
  static const _minGap = Duration(minutes: 1);

  VoidCallback? _onUpdateAvailable;
  String? _baseline;
  DateTime? _lastCheck;
  Timer? _timer;
  bool _started = false;
  bool _notified = false;

  /// Avvia i controlli (solo versione web di release). [onUpdateAvailable]
  /// viene chiamato una sola volta, quando c'è una versione più recente.
  Future<void> start({required VoidCallback onUpdateAvailable}) async {
    if (!kIsWeb || !kReleaseMode || _started) return;
    _started = true;
    _onUpdateAvailable = onUpdateAvailable;
    _baseline = await _fingerprint();
    // Senza impronta (es. server senza ETag) il controllo resta spento.
    if (_baseline == null) return;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(checkInterval, (_) => unawaited(check()));
  }

  void stop() {
    if (!_started) return;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _started = false;
  }

  /// Ricarica l'app scaricando la versione pubblicata.
  void reload() => platform.reloadApp();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(check());
  }

  Future<void> check() async {
    final baseline = _baseline;
    if (baseline == null || _notified) return;
    final now = DateTime.now();
    if (_lastCheck != null && now.difference(_lastCheck!) < _minGap) return;
    _lastCheck = now;

    final current = await _fingerprint();
    if (current == null || current == baseline) return;
    _notified = true;
    stop();
    _onUpdateAvailable?.call();
  }

  /// Impronta di main.dart.js pubblicato (ETag, in mancanza Last-Modified).
  Future<String?> _fingerprint() async {
    try {
      final uri = Uri.base.resolve('/main.dart.js').replace(
        queryParameters: {
          // evita risposte dalla cache del browser
          'v': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      final response = await http.head(uri);
      if (response.statusCode != 200) return null;
      return response.headers['etag'] ?? response.headers['last-modified'];
    } catch (error) {
      debugPrint('Controllo aggiornamento app non riuscito: $error');
      return null;
    }
  }
}
