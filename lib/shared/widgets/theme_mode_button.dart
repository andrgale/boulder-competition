import 'package:flutter/material.dart';

import '../../core/services/theme_mode_controller.dart';
import '../../l10n/app_localizations.dart';

/// Bottone "Tema": l'utente sceglie per sé chiaro, scuro, come il sistema
/// oppure il tema predefinito del team.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key, this.color});

  /// Colore dell'icona (es. bianco sulla barra blu dell'app soci).
  final Color? color;

  /// Valore della voce "predefinito del team".
  static const _teamDefault = 'team';

  static IconData _icon(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
  };

  String _label(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
    ThemeMode.dark => l10n.themeMessageCustom4,
    ThemeMode.system => l10n.themeMessageCustom5,
    ThemeMode.light => l10n.themeMessageCustom3,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        final userChoice = ThemeModeController.userChoice;
        final selected = userChoice == null
            ? _teamDefault
            : ThemeModeController.toDb(userChoice);

        PopupMenuItem<String> item(String value, String label, IconData icon) =>
            PopupMenuItem<String>(
              value: value,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon),
                title: Text(label),
                trailing: value == selected ? const Icon(Icons.check) : null,
              ),
            );

        return PopupMenuButton<String>(
          tooltip: l10n.themeMessageCustom1,
          icon: Icon(_icon(mode), color: color),
          onSelected: (value) => ThemeModeController.setUserChoice(
            value == _teamDefault ? null : ThemeModeController.fromDb(value),
          ),
          itemBuilder: (_) => [
            item(
              _teamDefault,
              l10n.themeMessageCustom2(
                _label(l10n, ThemeModeController.teamDefault),
              ),
              Icons.groups_outlined,
            ),
            const PopupMenuDivider(),
            for (final option in ThemeMode.values)
              item(
                ThemeModeController.toDb(option),
                _label(l10n, option),
                _icon(option),
              ),
          ],
        );
      },
    );
  }
}
