import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:boulder_competition/l10n/app_localizations.dart';

/// Guide utente ("pillole") pubblicate come PDF nel bucket pubblico `guide`
/// del progetto Supabase centrale: sono uguali per tutte le società, quindi
/// si aggiornano in un solo punto, senza rilasciare l'app.
///
/// Per aggiungere una guida: caricare il PDF nel bucket con il nome indicato
/// qui sotto e, se serve, collegarla alle route in [_byRoutePrefix].
abstract final class HelpGuides {
  /// Cartella pubblica delle guide di Boulder Competition in italiano (le
  /// guide di cycling_administration sono in guide/it).
  static const baseUrl =
      'https://mgcxeqtadkxayeavzpko.supabase.co/storage/v1/object/public/guide/boulder/it';

  static const gare = 'pillola-01-gare.pdf';
  static const iscrizioni = 'pillola-02-iscrizioni.pdf';
  static const boulder = 'pillola-03-boulder.pdf';
  static const checkin = 'pillola-04-check-in-liberatorie.pdf';
  static const classifiche = 'pillola-05-classifiche.pdf';
  static const statistiche = 'pillola-06-statistiche.pdf';
  static const parametriTeam = 'pillola-07-parametri-team.pdf';
  static const amministrazione = 'pillola-08-amministrazione.pdf';
  static const templateDocumenti = 'pillola-09-template-documenti.pdf';
  static const notifiche = 'pillola-10-notifiche.pdf';
  static const importIscritti = 'pillola-11-import-iscritti.pdf';

  /// Guida dell'app per smartphone (voce "Guida" della pagina Account).
  static const smartphone = 'pillola-smartphone.pdf';

  /// Guida generale del gestionale (voce "Guida" del menu profilo).
  static const desktop = 'pillola-desktop.pdf';

  /// Route (prefisso) -> guida. Una route corrisponde se è uguale al prefisso
  /// o ne è una sotto-route ("/competitions/edit/123" -> "/competitions");
  /// vince il prefisso più lungo. Le route con l'id della gara nel mezzo
  /// (/competitions/:id/registrations) si riconoscono in [guideForRoute].
  static const Map<String, String> _byRoutePrefix = {
    '/competitions': gare,
    '/categories': gare,
    '/registrations': iscrizioni,
    '/boulders': boulder,
    '/ascents-boulders': boulder,
    '/check-in': checkin,
    '/rankings': classifiche,
    '/import-jobs': importIscritti,
    '/import-job-rows': importIscritti,
    '/parametri': parametriTeam,
    '/parametri-doc': parametriTeam,
    '/parametri-mail': parametriTeam,
    '/notifiche-atleti': notifiche,
    '/push-notification': notifiche,
    '/security/roles': amministrazione,
    '/security/permissions': amministrazione,
    '/security/menus': amministrazione,
    '/security/profiles': amministrazione,
    '/security/email': amministrazione,
    '/security/notifiche': notifiche,
    '/security/notifiche-translation': notifiche,
    '/security/cancellazioni': amministrazione,
    '/security/log': amministrazione,
    '/security/categorytemplates': gare,
    '/security/doc': templateDocumenti,
  };

  /// Route che corrispondono solo in modo esatto (non le loro sotto-route).
  static const Map<String, String> _byExactRoute = {
    '/security': amministrazione,
  };

  /// Pagine della gara: `/competitions/:id/<sezione>`.
  static const Map<String, String> _bySection = {
    'registrations': iscrizioni,
    'boulders': boulder,
    'categories': gare,
    'statistics': statistiche,
    'qualifications': classifiche,
    'final': classifiche,
    'top-zone': classifiche,
  };

  /// Guida della route [path], oppure null se la pagina non ne ha una.
  static String? guideForRoute(String path) {
    final exact = _byExactRoute[path];
    if (exact != null) return exact;
    final segments = Uri.parse(path).pathSegments;
    if (segments.length == 3 &&
        (segments.first == 'competitions' || segments.first == 'rankings')) {
      final bySection = _bySection[segments[2]];
      if (bySection != null) return bySection;
    }
    String? best;
    var bestLength = -1;
    for (final entry in _byRoutePrefix.entries) {
      final prefix = entry.key;
      final matches = path == prefix || path.startsWith('$prefix/');
      if (matches && prefix.length > bestLength) {
        best = entry.value;
        bestLength = prefix.length;
      }
    }
    return best;
  }

  static Uri urlFor(String guide) => Uri.parse('$baseUrl/$guide');

  /// Apre la guida nel browser / visualizzatore PDF; se non ci riesce
  /// mostra un messaggio con l'indirizzo.
  static Future<void> open(BuildContext context, String guide) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final errorText = AppLocalizations.of(context)!.helpGuideOpenError;
    final url = urlFor(guide);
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
      messenger?.showSnackBar(SnackBar(content: Text('$errorText\n$url')));
    }
  }
}

/// Icona "?" che apre la guida della pagina corrente.
///
/// La guida si ricava dalla route di go_router; si può forzare con [guide]
/// (es. pagine aperte con Navigator.push, che non hanno una route).
/// Se la pagina non ha una guida, il pulsante non viene mostrato.
class HelpButton extends StatelessWidget {
  const HelpButton({super.key, this.guide});

  /// Nome del file della guida (una delle costanti di [HelpGuides]).
  final String? guide;

  static String? _currentPath(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.path;
    } catch (_) {
      // Pagina non costruita da go_router (dialog, Navigator.push).
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = guide == null ? _currentPath(context) : null;
    final resolved =
        guide ?? (path == null ? null : HelpGuides.guideForRoute(path));
    if (resolved == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return IconButton(
      tooltip: l10n.helpGuideTooltip,
      icon: const Icon(Icons.help_outline),
      onPressed: () => HelpGuides.open(context, resolved),
    );
  }
}
