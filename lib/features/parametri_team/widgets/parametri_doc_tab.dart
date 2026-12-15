import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/permission_service.dart';
import '../../../core/ui/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../data/parametri_doc_functions.dart';
import '../data/parametri_doc_service.dart';
import '../models/parametri_doc_model.dart';

/// Tab "Documenti" della pagina parametri: elenco delle righe di
/// `parametri_doc` (stile soci_registration_page.dart).
class ParametriDocTab extends StatefulWidget {
  const ParametriDocTab({super.key, this.service});

  /// Permette di iniettare un service (es. nei test).
  final ParametriDocService? service;

  @override
  State<ParametriDocTab> createState() => _ParametriDocTabState();
}

class _ParametriDocTabState extends State<ParametriDocTab>
    with AutomaticKeepAliveClientMixin {
  late final ParametriDocService service;
  final scrollController = ScrollController();
  List<ParametriDocModel> rows = [];
  bool loading = true;
  bool canWrite = false;
  bool checkingPermission = true;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    service = widget.service ?? ParametriDocService();
    refreshData();
    checkPermission();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> checkPermission() async {
    final allowed = await PermissionService.hasPermission('parametri.write');
    if (!mounted) return;
    setState(() {
      canWrite = allowed;
      checkingPermission = false;
    });
  }

  Future<void> refreshData() async {
    try {
      final result = await service.getParametriDoc();
      if (!mounted) return;
      setState(() {
        rows = result;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      _showMessage(l10n.parametriDocMessageCustom14(error.toString()));
    }
  }

  Future<void> createRow() async {
    final result = await context.push('/parametri-doc/new');
    if (result == true) await refreshData();
  }

  Future<void> editRow(ParametriDocModel row) async {
    final result = await context.push('/parametri-doc/edit/${row.id}');
    if (result == true) await refreshData();
  }

  Future<void> deleteRow(ParametriDocModel row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.parametriDocMessageCustom12),
        content: Text(
          l10n.parametriDocMessageCustom13(
            row.templateLabel,
            _functionLabel(row.paginaFunction),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await service.deleteParametriDoc(row.id);
      await refreshData();
    } catch (error) {
      if (!mounted) return;
      _showMessage(l10n.parametriDocMessageCustom15(error.toString()));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _functionLabel(String key) {
    final label = ParametriDocFunctions.labelOf(l10n, key);
    return label == null ? key : '$label ($key)';
  }

  Widget _buildCard(ParametriDocModel row, Widget child) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: row.attivo ? Colors.green : Colors.grey.shade400,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }

  Widget _flag(bool value, String tooltip) => Tooltip(
        message: tooltip,
        child: Icon(
          value ? Icons.check_circle : Icons.remove_circle_outline,
          size: 20,
          color: value ? Colors.green : Colors.grey,
        ),
      );

  Widget _tableRow(List<Widget> children) {
    const flexes = [3, 3, 1, 1, 1, 1, 1, 2];
    return Row(
      children: [
        for (var i = 0; i < children.length; i++)
          Expanded(
            flex: flexes[i],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: children[i],
            ),
          ),
      ],
    );
  }

  Widget _buildActions(ParametriDocModel row) {
    final enabled = canWrite && !checkingPermission;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.parametriDocMessageCustom11,
          icon: const Icon(Icons.edit),
          onPressed: enabled ? () => editRow(row) : null,
        ),
        IconButton(
          tooltip: l10n.commonDelete,
          icon: const Icon(Icons.delete),
          onPressed: enabled ? () => deleteRow(row) : null,
        ),
      ],
    );
  }

  Widget _functionCell(ParametriDocModel row) {
    final label = ParametriDocFunctions.labelOf(l10n, row.paginaFunction);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label ?? row.paginaFunction, overflow: TextOverflow.ellipsis),
        if (label != null)
          Text(
            row.paginaFunction,
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }

  Widget _buildMobileList() {
    if (rows.isEmpty) {
      return Center(child: Text(l10n.parametriDocMessageCustom2));
    }
    return ListView.separated(
      controller: scrollController,
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final row = rows[index];
        return _buildCard(
          row,
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _functionCell(row),
                const SizedBox(height: 8),
                Text('${l10n.parametriDocMessageCustom4}: ${row.templateLabel}'),
                Text('${l10n.parametriDocMessageCustom8}: ${row.ordine}'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    for (final (value, label) in [
                      (row.crea, l10n.parametriDocMessageCustom5),
                      (row.allegaMail, l10n.parametriDocMessageCustom6),
                      (row.upload, l10n.parametriDocMessageCustom7),
                      (row.attivo, l10n.parametriDocMessageCustom9),
                    ])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _flag(value, label),
                          const SizedBox(width: 4),
                          Text(label),
                        ],
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _buildActions(row),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTable() {
    if (rows.isEmpty) {
      return Center(child: Text(l10n.parametriDocMessageCustom2));
    }
    final labels = [
      l10n.parametriDocMessageCustom3,
      l10n.parametriDocMessageCustom4,
      l10n.parametriDocMessageCustom5,
      l10n.parametriDocMessageCustom6,
      l10n.parametriDocMessageCustom7,
      l10n.parametriDocMessageCustom8,
      l10n.parametriDocMessageCustom9,
      l10n.parametriDocMessageCustom10,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final listWidth = constraints.maxWidth < 900
            ? 900.0
            : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: listWidth,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: _tableRow(
                    labels
                        .map(
                          (label) => Text(
                            label,
                            style: Theme.of(context).textTheme.labelLarge,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return _buildCard(
                        row,
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: _tableRow([
                            _functionCell(row),
                            Text(
                              row.templateLabel,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _flag(row.crea, labels[2]),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _flag(row.allegaMail, labels[3]),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _flag(row.upload, labels[4]),
                            ),
                            Text(row.ordine.toString()),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _flag(row.attivo, labels[6]),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _buildActions(row),
                            ),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final screen = context.responsive;
    final canCreate = canWrite && !checkingPermission;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: canCreate ? createRow : null,
              icon: const Icon(Icons.add),
              label: Text(l10n.parametriDocMessageCustom1),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : switch (screen.screenSize) {
                    ScreenSize.mobile => _buildMobileList(),
                    ScreenSize.tablet || ScreenSize.desktop => _buildTable(),
                  },
          ),
        ],
      ),
    );
  }
}
