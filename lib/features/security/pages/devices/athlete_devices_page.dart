import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/responsive.dart';
import '../../../../core/ui/responsive_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/app_snackbar.dart';
import '../../../../shared/pdf/list_pdf_report.dart';
import '../../../../shared/pdf/pdf_export_button.dart';
import '../../../../shared/widgets/base_page.dart';
import '../../data/athlete_device_service.dart';
import '../../models/athlete_device_model.dart';

/// Sicurezza › Dispositivi (rotta /security/dispositivi, permesso
/// security.admin): atleti con almeno un dispositivo registrato, tipo di
/// telefono e ultimo accesso.
class AthleteDevicesPage extends StatefulWidget {
  const AthleteDevicesPage({super.key});

  @override
  State<AthleteDevicesPage> createState() => _AthleteDevicesPageState();
}

class _AthleteDevicesPageState extends State<AthleteDevicesPage> {
  static final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  final _service = AthleteDeviceService();
  final _scrollController = ScrollController();
  List<AthleteDeviceModel> _devices = [];
  bool _loading = true;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final devices = await _service.fetchAll();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppSnackbar.error(context, l10n.devicesMessageCustom8(error));
    }
  }

  String _typeLabel(AthleteDeviceType type) => switch (type) {
    AthleteDeviceType.ios => 'iPhone/iPad',
    AthleteDeviceType.android => 'Android',
    AthleteDeviceType.iosAndroid => l10n.devicesMessageCustom5,
    AthleteDeviceType.web => l10n.devicesMessageCustom6, // Solo browser
  };

  IconData _typeIcon(AthleteDeviceType type) => switch (type) {
    AthleteDeviceType.ios => Icons.phone_iphone,
    AthleteDeviceType.android => Icons.phone_android,
    AthleteDeviceType.iosAndroid => Icons.devices,
    AthleteDeviceType.web => Icons.language,
  };

  Color _typeColor(AthleteDeviceType type) => switch (type) {
    AthleteDeviceType.ios => Colors.blue.shade600,
    AthleteDeviceType.android => Colors.green.shade600,
    AthleteDeviceType.iosAndroid => Colors.purple.shade400,
    AthleteDeviceType.web => Colors.orange.shade800,
  };

  int _countByType(AthleteDeviceType type) =>
      _devices.where((d) => d.type == type).length;

  /// Sfondo chiaro dei chip nel PDF (colore pieno, senza trasparenza).
  Color _pdfBackground(Color color) =>
      Color.alphaBlend(color.withValues(alpha: 0.12), Colors.white);

  /// PDF dell'elenco a video, con gli stessi totalizzatori e colori.
  ListPdfReport? _buildPdfReport() {
    if (_loading) return null;
    return ListPdfReport(
      title: l10n.devicesMessageCustom1, // Dispositivi
      subtitle: l10n.devicesMessageCustom2,
      fileBaseName: 'dispositivi_atleti',
      emptyMessage: l10n.devicesMessageCustom7,
      counters: [
        ListPdfSummary(
          l10n.devicesMessageCustom9, // Totale
          _devices.length.toString(),
          background: _pdfBackground(Colors.blueGrey),
          foreground: Colors.blueGrey,
        ),
        for (final type in AthleteDeviceType.values)
          ListPdfSummary(
            _typeLabel(type),
            _countByType(type).toString(),
            background: _pdfBackground(_typeColor(type)),
            foreground: _typeColor(type),
          ),
      ],
      columns: [
        ListPdfColumn(l10n.administrationMessageCustom110, flex: 2), // Cognome
        ListPdfColumn(l10n.administrationMessageCustom112, flex: 2), // Nome
        ListPdfColumn(l10n.devicesMessageCustom3, flex: 2), // Telefono
        ListPdfColumn(l10n.devicesMessageCustom4, flex: 2), // Ultimo accesso
      ],
      rows: [
        for (final d in _devices)
          ListPdfRow(accent: _typeColor(d.type), [
            ListPdfCell(d.cognome),
            ListPdfCell(d.nome),
            ListPdfCell(
              _typeLabel(d.type),
              background: _pdfBackground(_typeColor(d.type)),
              color: _typeColor(d.type),
              bold: true,
            ),
            ListPdfCell(_dateFormat.format(d.lastSeenAt)),
          ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showBackButton: true,
      backRoute: '/security',
      title: l10n.devicesMessageCustom1, // Dispositivi
      subtitle: l10n.devicesMessageCustom2,
      loading: _loading,
      empty: _devices.isEmpty,
      emptyMessage: l10n.devicesMessageCustom7,
      // PDF dell'elenco (solo desktop, gestito dal pulsante)
      actions: [ListPdfButton(onBuild: _buildPdfReport)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTotals(),
          const SizedBox(height: 16),
          Expanded(
            child: context.responsive.isMobile
                ? _buildMobileList()
                : _buildTable(),
          ),
        ],
      ),
    );
  }

  /// Numero di atleti in totale e per tipo di telefono. Ogni riga dell'elenco è
  /// contata una volta sola: la somma dei tipi è uguale al totale.
  Widget _buildTotals() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _TotalCard(
          icon: Icons.people_outline,
          color: Colors.blueGrey,
          label: l10n.devicesMessageCustom9, // Totale
          value: _devices.length,
        ),
        for (final type in AthleteDeviceType.values)
          _TotalCard(
            icon: _typeIcon(type),
            color: _typeColor(type),
            label: _typeLabel(type),
            value: _countByType(type),
          ),
      ],
    );
  }

  Widget _buildMobileList() {
    return ListView.separated(
      itemCount: _devices.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final d = _devices[i];
        return Card(
          child: ListTile(
            leading: Icon(_typeIcon(d.type), color: _typeColor(d.type)),
            title: Text(
              '${d.cognome} ${d.nome}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${_typeLabel(d.type)}\n'
              '${l10n.devicesMessageCustom4}: '
              '${_dateFormat.format(d.lastSeenAt)}',
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _buildTable() {
    return Scrollbar(
      thumbVisibility: true,
      child: SingleChildScrollView(
        primary: true,
        child: ResponsiveTable(
          controller: _scrollController, // solo orizzontale
          columns: [
            DataColumn(label: Text(l10n.administrationMessageCustom110)), // Cognome
            DataColumn(label: Text(l10n.administrationMessageCustom112)), // Nome
            DataColumn(label: Text(l10n.devicesMessageCustom3)), // Telefono
            DataColumn(
              label: Text(l10n.devicesMessageCustom4), // Ultimo accesso
            ),
          ],
          rows: [
            for (final d in _devices)
              DataRow(
                cells: [
                  DataCell(Text(d.cognome)),
                  DataCell(Text(d.nome)),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _typeIcon(d.type),
                          size: 20,
                          color: _typeColor(d.type),
                        ),
                        const SizedBox(width: 8),
                        Text(_typeLabel(d.type)),
                      ],
                    ),
                  ),
                  DataCell(Text(_dateFormat.format(d.lastSeenAt))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Totalizzatore colorato in alto nella pagina.
class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(label, style: textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
