import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/base_page.dart';
import '../../cancellazione_account/pages/account_deletion_requests_page.dart'
    show kAccountDeletionColor;

class SecurityDashboardPage extends StatelessWidget {
  const SecurityDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cards = [
      _SecurityCard(
        icon: Icons.manage_accounts,
        title: l10n.administrationMessaggeCustom1,
        description: l10n.administrationMessaggeCustom2,
        route: '/security/roles',
        color: Colors.blue,
      ),
      _SecurityCard(
        icon: Icons.lock_outline,
        title: l10n.administrationMessaggeCustom3,
        description: l10n.administrationMessaggeCustom4,
        route: '/security/permissions',
        color: Colors.orange,
      ),
      _SecurityCard(
        icon: Icons.menu_book_outlined,
        title: l10n.administrationMessaggeCustom5,
        description: l10n.administrationMessaggeCustom6,
        route: '/security/menus',
        color: Colors.green,
      ),
      _SecurityCard(
        icon: Icons.people_outline,
        title: l10n.administrationMessaggeCustom7,
        description: l10n.administrationMessaggeCustom8,
        route: '/security/profiles',
        color: Colors.purple,
      ),
      _SecurityCard(
        icon: Icons.email_outlined,
        title: l10n.administrationMessaggeCustom9,
        description: l10n.administrationMessaggeCustom10,
        route: '/security/email',
        color: Colors.teal,
      ),
      _SecurityCard(
        icon: Icons.description_outlined,
        title: l10n.securityMessageCustom1,
        description: l10n.securityMessageCustom2,
        route: '/security/doc',
        color: Colors.deepOrange,
      ),
      _SecurityCard(
        icon: Icons.category_outlined,
        title: l10n.administrationMessageCustom170, // 'Categorie'
        description: l10n.administrationMessageCustom171, // 'Gestisci i template delle categorie'
        route: '/security/categorytemplates',
        color: Colors.indigo,
      ),
      _SecurityCard(
        icon: Icons.notifications_outlined,
        title: l10n.notificheMessageCustom1,
        description: l10n.notificheMessageCustom2,
        route: '/security/notifiche',
        color: Colors.amber.shade800,
      ),
      _SecurityCard(
        icon: Icons.person_remove_outlined,
        title: l10n.deleteAccountMessageCustom21,
        description: l10n.deleteAccountMessageCustom22,
        route: '/security/cancellazioni',
        color: kAccountDeletionColor,
      ),
      _SecurityCard(
        icon: Icons.manage_search,
        title: l10n.securityLogMessageCustom1, // Log / trace
        description: l10n.securityLogMessageCustom45,
        route: '/security/log',
        color: Colors.blueGrey,
      ),
      _SecurityCard(
        icon: Icons.devices,
        title: l10n.devicesMessageCustom1, // Dispositivi
        description: l10n.devicesMessageCustom2,
        route: '/security/dispositivi',
        color: Colors.cyan.shade700,
      ),
    ];

    return BasePage(
      title: l10n.administrationMessaggeCustom11,
      subtitle: l10n.administrationMessaggeCustom12,
      child: ListView(
        children: [
          // Card disposte su due righe: la larghezza si adatta allo spazio
          // disponibile (min 140, max 180); su schermi stretti il Wrap
          // manda a capo le card su più righe.
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final perRow = (cards.length / 2).ceil();
              final width =
                  ((constraints.maxWidth - spacing * (perRow - 1)) / perRow)
                      .clamp(140.0, 180.0);
              // limita la larghezza del Wrap a "perRow" card, così su
              // schermi larghi le card restano comunque su due righe
              final rowWidth = perRow * width + spacing * (perRow - 1) + 1;
              return Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: rowWidth < constraints.maxWidth
                      ? rowWidth
                      : constraints.maxWidth,
                  child: Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: cards
                        .map(
                          (card) =>
                              SizedBox(width: width, height: 135, child: card),
                        )
                        .toList(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SecurityCard extends StatelessWidget {
  const _SecurityCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.route,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final String route;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              // Flexible: la descrizione usa solo lo spazio rimasto, così la
              // Column non va mai in overflow (al limite il testo va in "...")
              Flexible(
                child: Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
