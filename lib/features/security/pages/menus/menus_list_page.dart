import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/pdf/list_pdf_report.dart';
import '../../../../shared/pdf/pdf_export_button.dart';
import '../../../../shared/widgets/base_page.dart';
import '../../../../shared/dialogs/app_confirm_dialog.dart';
import '../../../../shared/app_snackbar.dart';
import '../../data/menu_service_admin.dart';
import '../../models/menu_model.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';

/// Filtro dell'elenco: tutte le voci oppure solo quelle con il flag scelto.
enum _MenuFilter { all, desktop, mobile, mobileAmm }

class MenusListPage extends StatefulWidget {
  const MenusListPage({super.key});

  @override
  State<MenusListPage> createState() => _MenusListPageState();
}

class _MenusListPageState extends State<MenusListPage> {
  final service = MenuServiceAdmin();

  // controller condiviso tra Scrollbar e ListView
  final _scrollController = ScrollController();

  List<MenuModel> menus = [];
  bool loading = true;

  /// "Tutti" all'apertura della pagina.
  _MenuFilter _filter = _MenuFilter.all;

  @override
  void initState() {
    super.initState();
    loadMenus();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> loadMenus() async {
    try {
      final data = await service.getMenus();
      if (!mounted) return;
      setState(() {
        menus = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      AppSnackbar.error(
        context,
        AppLocalizations.of(
          context,
        )!.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  Future<void> deleteMenu(MenuModel m) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await AppConfirmDialog.showDelete(
      context: context,
      title: l10n.administrationMessaggeCustom25, // 'Elimina voce menu'
      message: l10n.administrationMessaggeCustom26(
        m.label,
      ), // 'Vuoi eliminare "{label}"?\nI sottomenu figli verranno eliminati a cascata.'
    );
    if (!confirm || !mounted) return;

    try {
      await service.deleteMenu(m.id);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        l10n.administrationMessaggeCustom34,
      ); // 'Voce eliminata'
      await loadMenus();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(
        context,
        l10n.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  List<MenuModel> get roots => menus.where((m) => m.parentId == null).toList();

  List<MenuModel> childrenOf(String parentId) =>
      menus.where((m) => m.parentId == parentId).toList();

  bool _matches(MenuModel m) => switch (_filter) {
    _MenuFilter.all => true,
    _MenuFilter.desktop => m.desktop,
    // Mobile: voci della home dell'app soci, esclusi i menu Amministrazione.
    _MenuFilter.mobile => m.mobile && !m.mobileAmm,
    _MenuFilter.mobileAmm => m.mobileAmm,
  };

  /// Voci di primo livello da mostrare con il filtro attivo: quelle che
  /// corrispondono, più quelle che hanno almeno un figlio che corrisponde
  /// (così il figlio resta sotto il suo padre).
  List<MenuModel> get _filteredRoots => roots
      .where((r) => _matches(r) || childrenOf(r.id).any(_matches))
      .toList();

  List<MenuModel> _filteredChildrenOf(String parentId) =>
      childrenOf(parentId).where(_matches).toList();

  // costruisce la lista piatta: root + figli indentati
  List<Widget> _buildMenuTiles() {
    return _filteredRoots.expand((root) {
      final kids = _filteredChildrenOf(root.id);
      return <Widget>[
        _MenuTile(
          menu: root,
          isRoot: true,
          onEdit: () async {
            await context.push('/security/menus/edit', extra: root);
            await loadMenus();
          },
          onDelete: () => deleteMenu(root),
          onAddChild: () async {
            await context.push('/security/menus/new', extra: root.id);
            await loadMenus();
          },
          onTranslations: () async {
            await context.push('/security/menus/translations', extra: root);
            await loadMenus();
          },
        ),
        ...kids.map(
          (kid) => _MenuTile(
            menu: kid,
            isRoot: false,
            onEdit: () async {
              await context.push('/security/menus/edit', extra: kid);
              await loadMenus();
            },
            onDelete: () => deleteMenu(kid),
            onAddChild: null,
            onTranslations: () async {
              await context.push('/security/menus/translations', extra: kid);
              await loadMenus();
            },
          ),
        ),
      ];
    }).toList();
  }

  /// PDF della struttura menu: stesso ordine della pagina (voce di primo
  /// livello seguita dai figli, rientrati), con i flag di visibilità che a
  /// video sono icone.
  ListPdfReport? _buildPdfReport() {
    if (loading) return null;
    final l10n = AppLocalizations.of(context)!;
    String yesNo(bool value) => value
        ? l10n.administrationMessageCustom105 // 'Sì'
        : l10n.administrationMessageCustom106; // 'No'
    ListPdfRow row(MenuModel m, {required bool isRoot}) => ListPdfRow([
      ListPdfCell(m.label, bold: isRoot, indent: isRoot ? 0 : 14),
      ListPdfCell(m.route),
      ListPdfCell(yesNo(m.visible)),
      ListPdfCell(yesNo(m.mobile)),
      ListPdfCell(yesNo(m.desktop)),
      ListPdfCell(yesNo(m.mobileAmm)),
      ListPdfCell('${m.displayOrder}'),
    ]);
    return ListPdfReport(
      title: l10n.administrationMessaggeCustom5, // 'Menu'
      subtitle: l10n.administrationMessaggeCustom36,
      fileBaseName: 'menu',
      emptyMessage: l10n.administrationMessaggeCustom33,
      columns: [
        ListPdfColumn(l10n.administrationMessaggeCustom42, flex: 3), // Etichetta
        ListPdfColumn(l10n.administrationMessaggeCustom44, flex: 3), // Route
        ListPdfColumn(
          l10n.administrationMessaggeCustom54, // Visibile
          align: ListPdfAlign.center,
        ),
        ListPdfColumn(
          l10n.administrationMessaggeCustom55, // Mostra su Mobile
          align: ListPdfAlign.center,
        ),
        ListPdfColumn(
          l10n.administrationMessaggeCustom56, // Mostra su Desktop
          align: ListPdfAlign.center,
        ),
        ListPdfColumn(
          l10n.administrationMessaggeCustom85, // Menu amm. (smartphone)
          flex: 2,
          align: ListPdfAlign.center,
        ),
        ListPdfColumn(
          l10n.administrationMessaggeCustom50, // Ordine
          align: ListPdfAlign.right,
        ),
      ],
      // Stesse voci della pagina, con il filtro attivo.
      rows: [
        for (final root in _filteredRoots) ...[
          row(root, isRoot: true),
          for (final kid in _filteredChildrenOf(root.id))
            row(kid, isRoot: false),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BasePage(
      showBackButton: true,
      backRoute: '/security',
      title: l10n.administrationMessaggeCustom5, // 'Menu'
      subtitle:
          l10n.administrationMessaggeCustom36, // 'Struttura di navigazione'
      loading: loading,
      empty: !loading && menus.isEmpty,
      emptyMessage: l10n
          .administrationMessaggeCustom33, // 'Nessuna voce menu configurata'
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push('/security/menus/new');
            await loadMenus();
          },
          icon: const Icon(Icons.add),
          label: Text(l10n.administrationMessaggeCustom28), // 'Nuova Voce'
        ),
        // PDF della struttura menu (solo desktop, gestito dal pulsante)
        ListPdfButton(onBuild: _buildPdfReport),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Filtro per piattaforma ──────────────────────
          SegmentedButton<_MenuFilter>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: _MenuFilter.all,
                label: Text(l10n.menuFilterMessageCustom1), // 'Tutti'
              ),
              ButtonSegment(
                value: _MenuFilter.desktop,
                icon: const Icon(Icons.desktop_windows, size: 18),
                label: Text(l10n.menuFilterMessageCustom2), // 'Desktop'
              ),
              ButtonSegment(
                value: _MenuFilter.mobile,
                icon: const Icon(Icons.smartphone, size: 18),
                label: Text(l10n.menuFilterMessageCustom3), // 'Mobile'
              ),
              ButtonSegment(
                value: _MenuFilter.mobileAmm,
                icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                label: Text(l10n.menuFilterMessageCustom4), // 'Mobile Amm'
              ),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: context.softBorder),
              ),
              clipBehavior: Clip.antiAlias,
              // ── Scrollbar avvolge la ListView ────────────────
              child: _filteredRoots.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.menuFilterMessageCustom5, // 'Nessuna voce per questo filtro'
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  : Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: true,
                      child: ListView(
                        controller: _scrollController,
                        children: _buildMenuTiles(),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// MENU TILE
// ──────────────────────────────────────────────────────────────

class _MenuTile extends StatelessWidget {
  final MenuModel menu;
  final bool isRoot;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onAddChild;
  final VoidCallback onTranslations;

  const _MenuTile({
    required this.menu,
    required this.isRoot,
    required this.onEdit,
    required this.onDelete,
    this.onAddChild,
    required this.onTranslations,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.softBorder)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.only(left: isRoot ? 20 : 48, right: 8),
        leading: Icon(
          isRoot ? Icons.menu : Icons.subdirectory_arrow_right,
          color: isRoot ? Colors.blue.shade700 : Colors.grey,
        ),
        title: Text(
          menu.label,
          style: TextStyle(
            fontWeight: isRoot ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          menu.route,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // badge visibilità / piattaforme
            _VisibilityBadge(
              visible: menu.visible,
              mobile: menu.mobile,
              desktop: menu.desktop,
              mobileAmm: menu.mobileAmm,
            ),
            const SizedBox(width: 8),
            // numero ordine
            Chip(
              label: Text('${menu.displayOrder}'),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: l10n.administrationMessaggeCustom29, // 'Traduzioni'
              icon: const Icon(Icons.translate),
              onPressed: onTranslations,
            ),
            if (onAddChild != null)
              IconButton(
                tooltip:
                    l10n.administrationMessaggeCustom30, // 'Aggiungi figlio'
                icon: const Icon(Icons.add),
                onPressed: onAddChild,
              ),
            IconButton(
              tooltip: l10n.administrationMessaggeCustom31, // 'Modifica'
              icon: const Icon(Icons.edit),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: l10n.administrationMessaggeCustom32, // 'Elimina'
              icon: const Icon(Icons.delete),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// VISIBILITY BADGE
// ──────────────────────────────────────────────────────────────

class _VisibilityBadge extends StatelessWidget {
  final bool visible;
  final bool mobile;
  final bool desktop;
  final bool mobileAmm;

  const _VisibilityBadge({
    required this.visible,
    required this.mobile,
    required this.desktop,
    required this.mobileAmm,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          visible ? Icons.visibility : Icons.visibility_off,
          size: 16,
          color: visible ? Colors.green : Colors.grey,
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.smartphone,
          size: 16,
          color: mobile ? Colors.blue : Colors.grey.shade300,
        ),
        const SizedBox(width: 2),
        Icon(
          Icons.desktop_windows,
          size: 16,
          color: desktop ? Colors.blue : Colors.grey.shade300,
        ),
        if (mobileAmm) ...[
          const SizedBox(width: 2),
          const Icon(
            Icons.admin_panel_settings_outlined,
            size: 16,
            color: Colors.deepOrange,
          ),
        ],
      ],
    );
  }
}
