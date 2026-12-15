import 'package:boulder_competition/shared/help/help_button.dart';
import 'package:flutter/material.dart';

import '../../core/ui/app_theme.dart';
import 'member_back_button.dart';
import 'base_page.dart';

/// Pagina con gli stessi parametri di [BasePage]:
///   - [mobile] = false: [BasePage] (app di amministrazione, invariata)
///   - [mobile] = true : Scaffold con AppBar in stile area soci (pagine
///     smartphone del menu Amministrazione che riusano le pagine desktop).
class AdaptivePage extends StatelessWidget {
  const AdaptivePage({
    super.key,
    required this.mobile,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.showBackButton = false,
    this.backRoute,
  });

  final bool mobile;
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool showBackButton;
  final String? backRoute;

  @override
  Widget build(BuildContext context) {
    if (!mobile) {
      return BasePage(
        title: title,
        subtitle: subtitle,
        actions: actions,
        floatingActionButton: floatingActionButton,
        floatingActionButtonLocation: floatingActionButtonLocation,
        showBackButton: showBackButton,
        backRoute: backRoute,
        child: child,
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground(const Color(0xFFF4F8FC)),
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      appBar: AppBar(
        // smartphone: freccia sempre presente (torna alla home se serve)
        leading: const MemberBackButton(),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          for (final action in actions ?? const <Widget>[])
            Padding(padding: const EdgeInsets.only(right: 8), child: action),
          const HelpButton(),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: child,
        ),
      ),
    );
  }
}
