import 'package:shared_preferences/shared_preferences.dart';

import 'web_install_stub.dart'
    if (dart.library.js_interop) 'web_install_web.dart'
    as platform;

/// Cosa proporre al socio che usa l'app soci dal browser del telefono.
enum WebInstallOffer {
  /// Niente: app nativa, computer, app già installata, "Non ora" recente,
  /// oppure browser Android che non permette l'installazione.
  none,

  /// Android: pulsante "Installa" che apre la finestra del browser.
  prompt,

  /// iPhone: istruzioni Condividi > Aggiungi alla schermata Home.
  iosInstructions,
}

/// Esito del pulsante "Installa" su Android.
enum WebInstallResult { accepted, dismissed, unavailable }

/// Installazione della versione web nella schermata Home del telefono.
/// I dati arrivano dallo script window.cyclingInstall in web/index.html.
class WebInstallService {
  WebInstallService._();

  static final WebInstallService instance = WebInstallService._();

  static const _dismissedKey = 'web_install_dismissed_at';

  /// Dopo "Non ora" l'invito non ricompare per questo periodo.
  static const snoozeDuration = Duration(days: 7);

  Future<WebInstallOffer> currentOffer() async {
    final api = platform.webInstallApi();
    if (api == null || api.isStandalone || !api.isMobile) {
      return WebInstallOffer.none;
    }
    if (await _snoozed()) return WebInstallOffer.none;
    if (api.isIos) return WebInstallOffer.iosInstructions;
    return api.canPrompt ? WebInstallOffer.prompt : WebInstallOffer.none;
  }

  /// Android: apre la finestra di installazione del browser.
  Future<WebInstallResult> prompt() async {
    final api = platform.webInstallApi();
    if (api == null) return WebInstallResult.unavailable;
    switch (await api.prompt()) {
      case 'accepted':
        return WebInstallResult.accepted;
      case 'dismissed':
        return WebInstallResult.dismissed;
      default:
        return WebInstallResult.unavailable;
    }
  }

  /// "Non ora": l'invito torna tra [snoozeDuration].
  Future<void> snooze() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _dismissedKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // memoria del browser non disponibile: l'invito tornerà al prossimo avvio
    }
  }

  Future<bool> _snoozed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(_dismissedKey);
      if (millis == null) return false;
      final since = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(millis),
      );
      return since < snoozeDuration;
    } catch (_) {
      return false;
    }
  }
}

/// Dati letti dal browser (vedi web_install_web.dart).
abstract class WebInstallApi {
  bool get isStandalone;
  bool get isIos;
  bool get isMobile;
  bool get canPrompt;

  /// 'accepted' | 'dismissed' | 'unavailable'
  Future<String> prompt();
}
