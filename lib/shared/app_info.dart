import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/parametri_team/data/parametri_team_service.dart';
import '../l10n/app_localizations.dart';

/// Informazioni sull'app (finestra "Informazioni") e informativa privacy,
/// condivise dall'app atleti (pagina Account) e dal gestionale (menu profilo).
abstract final class AppInfo {
  static const appName = 'Boulder Competition';
  static const developers = 'Galeazzo Andrea - Baraldo Davide';
  static const supportEmail = 'andrea.galeazzo@virgilio.it';

  /// Informativa generica pubblicata su Cloudflare (web/privacy.html): si
  /// apre quando il cliente non ha caricato il proprio PDF.
  static final genericPrivacyUrl = Uri.parse(
    'https://boulder-athlete.pages.dev/privacy.html',
  );

  /// Versione della build in uso, es. "1.0.4 (4)". Viene dal pacchetto
  /// compilato (--build-name/--build-number, altrimenti pubspec.yaml):
  /// app atleti e gestionale hanno quindi ciascuno la propria.
  static Future<String?> version() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final build = info.buildNumber.trim();
      return build.isEmpty ? info.version : '${info.version} ($build)';
    } catch (e) {
      debugPrint('Versione app non disponibile: $e');
      return null;
    }
  }

  /// Informativa del cliente: PDF caricato dal gestionale (parametri_team.
  /// path_privacy, bucket privacy), letto al momento; altrimenti la generica.
  static Future<Uri> privacyUrl() async {
    try {
      final service = ParametriTeamService();
      final parametri = await service.getParametriTeam();
      final path = parametri?.pathPrivacy?.trim();
      if (path != null && path.isNotEmpty) {
        return Uri.parse(service.privacyPublicUrl(path));
      }
    } catch (e) {
      debugPrint('Informativa del cliente non disponibile: $e');
    }
    return genericPrivacyUrl;
  }

  static Future<void> openPrivacy(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final url = await privacyUrl();
    var opened = false;
    try {
      opened = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger?.showSnackBar(SnackBar(content: Text(url.toString())));
    }
  }

  /// Finestra "Informazioni" standard (con il pulsante delle licenze).
  static Future<void> showAbout(BuildContext context) async {
    final appVersion = await version();
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    showAboutDialog(
      context: context,
      applicationName: appName,
      applicationVersion: l10n.memberAccountMessageCustom5(appVersion ?? '—'),
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'assets/app_icon/app_icon.png',
          width: 48,
          height: 48,
        ),
      ),
      children: [
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.code),
          title: Text(l10n.memberAccountMessageCustom6), // 'Sviluppatori'
          subtitle: const Text(developers),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.support_agent_outlined),
          title: Text(l10n.memberAccountMessageCustom7), // 'Supporto'
          subtitle: const Text(supportEmail),
          onTap: () => launchUrl(
            Uri(
              scheme: 'mailto',
              path: supportEmail,
              // query con %20: queryParameters userebbe "+" per gli spazi,
              // che alcuni programmi di posta mostrano così com'è.
              query:
                  'subject=${Uri.encodeComponent('$appName ${appVersion ?? ''}'.trim())}',
            ),
          ),
        ),
      ],
    );
  }
}
