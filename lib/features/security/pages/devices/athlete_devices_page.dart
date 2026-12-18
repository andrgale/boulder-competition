import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/responsive.dart';
import '../../../../core/ui/responsive_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/app_snackbar.dart';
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
      child: context.responsive.isMobile ? _buildMobileList() : _buildTable(),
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
            leading: Icon(_typeIcon(d.type)),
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
                        Icon(_typeIcon(d.type), size: 20),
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
