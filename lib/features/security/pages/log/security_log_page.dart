import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/app_snackbar.dart';
import '../../../../shared/widgets/base_page.dart';
import '../../../excel/data/simple_excel_builder.dart';
import '../../data/audit_log_service.dart';
import '../../models/audit_log_model.dart';

/// Log / trace delle operazioni sul database (rotta /security/log,
/// permesso security.log.read). Filtri in abbinata: periodo (predefinito
/// oggi - 3 giorni / oggi), utente che ha eseguito l'operazione, atleta,
/// gara, tabella, tipo di operazione e transazione.
class SecurityLogPage extends StatefulWidget {
  const SecurityLogPage({super.key});

  @override
  State<SecurityLogPage> createState() => _SecurityLogPageState();
}

class _SecurityLogPageState extends State<SecurityLogPage> {
  final _service = AuditLogService();
  final _scrollController = ScrollController();
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _timeFormat = DateFormat('dd/MM/yyyy HH:mm:ss');

  // filtri
  late DateTime _from;
  late DateTime _to;
  AuditLookup? _user;
  AuditLookup? _member;
  AuditLookup? _item;
  String? _table;
  AuditOperation? _operation;
  int? _txId;
  // incrementato a ogni "Reimposta" per ricreare i campi di ricerca vuoti
  int _resetKey = 0;

  // dati
  List<AuditLookup> _users = [];
  List<AuditLookup> _members = [];
  List<AuditLookup> _items = [];
  List<String> _tables = [];
  Map<String, AuditLookup> _memberById = {};
  Map<String, AuditLookup> _itemById = {};
  List<AuditLogModel> _rows = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _exporting = false;
  int _searchSeq = 0;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _setDefaultDates();
    _init();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _setDefaultDates() {
    final now = DateTime.now();
    _to = DateTime(now.year, now.month, now.day);
    _from = _to.subtract(const Duration(days: 3));
  }

  Future<void> _init() async {
    try {
      final results = await Future.wait([
        _service.getUsers(),
        _service.getMembers(),
        _service.getItems(),
        _service.getTrackedTables(),
      ]);
      if (!mounted) return;
      setState(() {
        _users = results[0] as List<AuditLookup>;
        _members = results[1] as List<AuditLookup>;
        _items = results[2] as List<AuditLookup>;
        _tables = results[3] as List<String>;
        _memberById = {for (final m in _members) m.id: m};
        _itemById = {for (final i in _items) i.id: i};
      });
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, l10n.securityLogMessageCustom17(e.toString()));
      }
    }
    await _search();
  }

  /// Nuova ricerca (o pagina successiva con [more]). Le risposte di ricerche
  /// superate da una più recente vengono ignorate.
  Future<void> _search({bool more = false}) async {
    if (_from.isAfter(_to)) {
      AppSnackbar.error(context, l10n.securityLogMessageCustom40);
      return;
    }
    final seq = ++_searchSeq;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
    });
    try {
      final rows = await _service.search(
        from: _from,
        to: _to,
        profileId: _user?.id,
        athleteId: _member?.id,
        competitionId: _item?.id,
        tableName: _table,
        operation: _operation,
        txId: _txId,
        offset: more ? _rows.length : 0,
      );
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _rows = more ? [..._rows, ...rows] : rows;
        _hasMore = rows.length == AuditLogService.pageSize;
        _loading = false;
        _loadingMore = false;
      });
      if (!more && _scrollController.hasClients) _scrollController.jumpTo(0);
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
      });
      AppSnackbar.error(context, l10n.securityLogMessageCustom17(e.toString()));
    }
  }

  void _update(VoidCallback change) {
    setState(change);
    _search();
  }

  void _reset() {
    _update(() {
      _setDefaultDates();
      _user = null;
      _member = null;
      _item = null;
      _table = null;
      _operation = null;
      _txId = null;
      _resetKey++;
    });
  }

  Future<void> _pickDate({required bool from}) async {
    final picked = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: from ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      cancelText: l10n.commonCancel,
    );
    if (picked == null) return;
    _update(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  // ── etichette ──────────────────────────────────────────────────────────

  String _operationLabel(AuditOperation op) => switch (op) {
    AuditOperation.insert => l10n.securityLogMessageCustom11,
    AuditOperation.update => l10n.securityLogMessageCustom12,
    AuditOperation.delete => l10n.securityLogMessageCustom13,
  };

  Color _operationColor(AuditOperation op) => switch (op) {
    AuditOperation.insert => Colors.green.shade700,
    AuditOperation.update => Colors.blue.shade700,
    AuditOperation.delete => Colors.red.shade700,
  };

  String _sourceLabel(AuditLogModel row) => switch (row.source) {
    'authenticated' => l10n.securityLogMessageCustom36, // App
    'service_role' => l10n.securityLogMessageCustom37, // Servizio
    'anon' => l10n.securityLogMessageCustom38, // Anonimo
    'sql' => l10n.securityLogMessageCustom39, // SQL / Dashboard
    _ => row.source,
  };

  String _userLabel(AuditLogModel row) =>
      row.userName ?? row.userEmail ?? l10n.securityLogMessageCustom42;

  /// Atleta / gara collegati, altrimenti la chiave del record.
  String _reference(AuditLogModel row) {
    final parts = <String>[
      if (row.athleteId != null)
        _memberById[row.athleteId]?.label ?? row.athleteId!,
      if (row.competitionId != null) _itemById[row.competitionId]?.label ?? row.competitionId!,
    ];
    return parts.isEmpty ? (row.recordId ?? '') : parts.join(' · ');
  }

  String _value(Object? value) {
    if (value == null) return '—';
    if (value is String) return value;
    return const JsonEncoder.withIndent('  ').convert(value);
  }

  // ── export Excel ───────────────────────────────────────────────────────

  /// Valore di un campo per Excel: testo così com'è, il resto in JSON.
  String? _excelValue(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    return jsonEncode(value);
  }

  /// Esporta TUTTE le righe della ricerca corrente (non solo quelle
  /// caricate a video), fino a AuditLogService.exportMaxRows.
  Future<void> _exportExcel() async {
    if (_exporting || _loading) return;
    setState(() => _exporting = true);
    try {
      var rows = await _service.searchAll(
        from: _from,
        to: _to,
        profileId: _user?.id,
        athleteId: _member?.id,
        competitionId: _item?.id,
        tableName: _table,
        operation: _operation,
        txId: _txId,
      );
      final overLimit = rows.length > AuditLogService.exportMaxRows;
      if (overLimit) rows = rows.sublist(0, AuditLogService.exportMaxRows);
      if (!mounted) return;

      String? lookupLabel(Map<String, AuditLookup> byId, String? id) =>
          id == null ? null : (byId[id]?.label ?? id);

      final operations = ExcelSheetData(
        name: l10n.securityLogMessageCustom47, // Operazioni
        headers: [
          l10n.securityLogMessageCustom19, // Data/ora
          l10n.securityLogMessageCustom5, // Utente
          'Email',
          l10n.securityLogMessageCustom27, // Ruoli
          l10n.securityLogMessageCustom28, // Provenienza
          l10n.securityLogMessageCustom52, // Ruolo database
          l10n.securityLogMessageCustom29, // Indirizzo IP
          l10n.securityLogMessageCustom30, // Dispositivo
          l10n.securityLogMessageCustom44, // Operazione
          l10n.securityLogMessageCustom8, // Tabella
          l10n.securityLogMessageCustom32, // Record
          l10n.securityLogMessageCustom6, // Socio
          l10n.securityLogMessageCustom7, // Articolo
          l10n.securityLogMessageCustom21, // Campi modificati
          l10n.securityLogMessageCustom31, // Transazione
          l10n.securityLogMessageCustom54, // ID log
        ],
        columnWidths: const {0: 20, 7: 30, 10: 38, 13: 40},
        rows: [
          for (final row in rows)
            [
              row.ts,
              _userLabel(row),
              row.userEmail,
              row.appRoles.join(', '),
              _sourceLabel(row),
              row.dbRole,
              row.clientIp,
              row.userAgent,
              _operationLabel(row.operation),
              row.tableName,
              row.recordId,
              lookupLabel(_memberById, row.athleteId),
              lookupLabel(_itemById, row.competitionId),
              row.changedFields.join(', '),
              row.txId,
              row.id,
            ],
        ],
      );

      final fields = ExcelSheetData(
        name: l10n.securityLogMessageCustom48, // Dettaglio campi
        headers: [
          l10n.securityLogMessageCustom54, // ID log
          l10n.securityLogMessageCustom19, // Data/ora
          l10n.securityLogMessageCustom5, // Utente
          l10n.securityLogMessageCustom44, // Operazione
          l10n.securityLogMessageCustom8, // Tabella
          l10n.securityLogMessageCustom32, // Record
          l10n.securityLogMessageCustom23, // Campo
          l10n.securityLogMessageCustom24, // Prima
          l10n.securityLogMessageCustom25, // Dopo
        ],
        columnWidths: const {1: 20, 5: 38, 7: 50, 8: 50},
        rows: [
          for (final row in rows)
            for (final field in row.detailFields)
              [
                row.id,
                row.ts,
                _userLabel(row),
                _operationLabel(row.operation),
                row.tableName,
                row.recordId,
                field,
                _excelValue(row.oldData?[field]),
                _excelValue(row.newData?[field]),
              ],
        ],
      );

      final filters = ExcelSheetData(
        name: l10n.securityLogMessageCustom49, // Filtri
        withFilter: false,
        headers: [
          l10n.securityLogMessageCustom50, // Filtro
          l10n.securityLogMessageCustom26, // Valore
        ],
        columnWidths: const {0: 24, 1: 60},
        rows: [
          [
            l10n.securityLogMessageCustom55, // Periodo
            '${_dateFormat.format(_from)} - ${_dateFormat.format(_to)}',
          ],
          [l10n.securityLogMessageCustom5, _user?.label ?? '—'],
          [l10n.securityLogMessageCustom6, _member?.label ?? '—'],
          [l10n.securityLogMessageCustom7, _item?.label ?? '—'],
          [
            l10n.securityLogMessageCustom8,
            _table ?? l10n.securityLogMessageCustom9,
          ],
          [
            l10n.securityLogMessageCustom44,
            _operation == null
                ? l10n.securityLogMessageCustom10
                : _operationLabel(_operation!),
          ],
          if (_txId != null) [l10n.securityLogMessageCustom31, '$_txId'],
          [l10n.securityLogMessageCustom56, rows.length], // Righe esportate
          [l10n.securityLogMessageCustom57, DateTime.now()], // Esportato il
        ],
      );

      final bytes = SimpleExcelBuilder.build([operations, fields, filters]);
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());

      // "Salva con nome": l'utente sceglie cartella e nome del file
      var path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.securityLogMessageCustom58,
        fileName: 'log_operazioni_$stamp.xlsx',
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        bytes: bytes, // usato da web, Android e iOS
      );
      if (path == null) return; // annullato
      // su desktop il picker restituisce solo il percorso: il file va scritto
      final isDesktop =
          !kIsWeb &&
          (Platform.isMacOS || Platform.isWindows || Platform.isLinux);
      if (isDesktop) {
        if (!path.toLowerCase().endsWith('.xlsx')) path = '$path.xlsx';
        await File(path).writeAsBytes(bytes, flush: true);
      }
      if (!mounted) return;
      if (overLimit) {
        AppSnackbar.error(
          context,
          l10n.securityLogMessageCustom61('${AuditLogService.exportMaxRows}'),
        );
      } else {
        AppSnackbar.success(
          context,
          l10n.securityLogMessageCustom59(rows.length),
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, l10n.securityLogMessageCustom60(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // ── filtri ─────────────────────────────────────────────────────────────

  Widget _buildFilters(Responsive screen) {
    double w(double desktop) => screen.isMobile ? double.infinity : desktop;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: screen.isMobile ? 160 : 170,
              child: _DateField(
                label: l10n.securityLogMessageCustom3, // Dal
                value: _dateFormat.format(_from),
                onTap: () => _pickDate(from: true),
              ),
            ),
            SizedBox(
              width: screen.isMobile ? 160 : 170,
              child: _DateField(
                label: l10n.securityLogMessageCustom4, // Al
                value: _dateFormat.format(_to),
                onTap: () => _pickDate(from: false),
              ),
            ),
            SizedBox(
              width: w(260),
              child: _LookupField(
                key: ValueKey('user-$_resetKey'),
                label: l10n.securityLogMessageCustom5, // Utente
                hint: l10n.securityLogMessageCustom43,
                options: _users,
                clearTooltip: l10n.commonClearSearch,
                onChanged: (v) => _update(() => _user = v),
              ),
            ),
            SizedBox(
              width: w(260),
              child: _LookupField(
                key: ValueKey('member-$_resetKey'),
                label: l10n.securityLogMessageCustom6, // Socio
                hint: l10n.securityLogMessageCustom43,
                options: _members,
                clearTooltip: l10n.commonClearSearch,
                onChanged: (v) => _update(() => _member = v),
              ),
            ),
            SizedBox(
              width: w(260),
              child: _LookupField(
                key: ValueKey('item-$_resetKey'),
                label: l10n.securityLogMessageCustom7, // Articolo
                hint: l10n.securityLogMessageCustom14,
                options: _items,
                clearTooltip: l10n.commonClearSearch,
                onChanged: (v) => _update(() => _item = v),
              ),
            ),
            SizedBox(
              width: w(240),
              child: DropdownButtonFormField<String?>(
                key: ValueKey('table-$_resetKey'),
                initialValue: _table,
                isExpanded: true,
                menuMaxHeight: 360,
                decoration: InputDecoration(
                  labelText: l10n.securityLogMessageCustom8, // Tabella
                  isDense: true,
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.securityLogMessageCustom9), // Tutte
                  ),
                  for (final t in _tables)
                    DropdownMenuItem<String?>(value: t, child: Text(t)),
                ],
                onChanged: (v) => _update(() => _table = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(l10n.securityLogMessageCustom10), // Tutte
              selected: _operation == null,
              onSelected: (_) => _update(() => _operation = null),
            ),
            for (final op in AuditOperation.values)
              ChoiceChip(
                label: Text(_operationLabel(op)),
                selected: _operation == op,
                onSelected: (_) => _update(() => _operation = op),
              ),
            if (_txId != null)
              InputChip(
                label: Text(l10n.securityLogMessageCustom34('$_txId')),
                onDeleted: () => _update(() => _txId = null),
              ),
            TextButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: Text(l10n.securityLogMessageCustom15), // Reimposta
            ),
          ],
        ),
      ],
    );
  }

  // ── risultati ──────────────────────────────────────────────────────────

  Widget _operationBadge(AuditOperation op) {
    final color = _operationColor(op);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          _operationLabel(op),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _card(Widget child) => Card(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: child,
  );

  Widget _tableRow(List<Widget> children) {
    const flexes = [3, 3, 2, 3, 4, 4, 1];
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

  Widget _footer() {
    if (!_hasMore) return const SizedBox(height: 16);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: _loadingMore
            ? const CircularProgressIndicator()
            : OutlinedButton.icon(
                onPressed: () => _search(more: true),
                icon: const Icon(Icons.expand_more),
                label: Text(l10n.securityLogMessageCustom18), // Carica altri
              ),
      ),
    );
  }

  Widget _buildResults(Responsive screen) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_rows.isEmpty) {
      return Center(child: Text(l10n.securityLogMessageCustom16));
    }
    final count = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        l10n.securityLogMessageCustom41(_rows.length),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
    return screen.isMobile ? _buildMobile(count) : _buildTable(count);
  }

  Widget _buildMobile(Widget count) {
    return ListView.separated(
      controller: _scrollController,
      itemCount: _rows.length + 2,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == 0) return count;
        if (index == _rows.length + 1) return _footer();
        final row = _rows[index - 1];
        return _card(
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openDetail(row),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(_timeFormat.format(row.ts))),
                      _operationBadge(row.operation),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    row.tableName,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(_reference(row), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    '${_userLabel(row)} · ${_sourceLabel(row)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (row.changedFields.isNotEmpty)
                    Text(
                      row.changedFields.join(', '),
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTable(Widget count) {
    final labels = [
      l10n.securityLogMessageCustom19, // Data/ora
      l10n.securityLogMessageCustom5, // Utente
      l10n.securityLogMessageCustom44, // Operazione
      l10n.securityLogMessageCustom8, // Tabella
      l10n.securityLogMessageCustom20, // Riferimento
      l10n.securityLogMessageCustom21, // Campi modificati
      '',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        count,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: _tableRow([
            for (final label in labels)
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
                overflow: TextOverflow.ellipsis,
              ),
          ]),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            itemCount: _rows.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              if (index == _rows.length) return _footer();
              final row = _rows[index];
              return _card(
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openDetail(row),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: _tableRow([
                      Text(_timeFormat.format(row.ts)),
                      Tooltip(
                        message: [
                          if (row.userEmail != null) row.userEmail!,
                          if (row.appRoles.isNotEmpty) row.appRoles.join(', '),
                          _sourceLabel(row),
                        ].join('\n'),
                        child: Text(
                          _userLabel(row),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _operationBadge(row.operation),
                      Text(row.tableName, overflow: TextOverflow.ellipsis),
                      Text(_reference(row), overflow: TextOverflow.ellipsis),
                      Text(
                        row.changedFields.join(', '),
                        overflow: TextOverflow.ellipsis,
                      ),
                      IconButton(
                        tooltip: l10n.securityLogMessageCustom22, // Dettaglio
                        icon: const Icon(Icons.visibility_outlined),
                        onPressed: () => _openDetail(row),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── dettaglio ──────────────────────────────────────────────────────────

  Future<void> _openDetail(AuditLogModel row) async {
    final showTransaction = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _AuditDetailDialog(
        row: row,
        title:
            '${_operationLabel(row.operation)} · ${row.tableName} · '
            '${_timeFormat.format(row.ts)}',
        meta: [
          (l10n.securityLogMessageCustom5, _userLabel(row)), // Utente
          if (row.userEmail != null) ('Email', row.userEmail!),
          (
            l10n.securityLogMessageCustom27, // Ruoli
            row.appRoles.isEmpty ? '—' : row.appRoles.join(', '),
          ),
          (
            l10n.securityLogMessageCustom28, // Provenienza
            '${_sourceLabel(row)} (${row.dbRole})',
          ),
          if (row.clientIp != null)
            (l10n.securityLogMessageCustom29, row.clientIp!), // IP
          if (row.userAgent != null)
            (l10n.securityLogMessageCustom30, row.userAgent!), // Dispositivo
          (l10n.securityLogMessageCustom20, _reference(row)), // Riferimento
          (l10n.securityLogMessageCustom32, row.recordId ?? '—'), // Record
          (l10n.securityLogMessageCustom31, '${row.txId}'), // Transazione
        ],
        fieldsHeader: row.operation == AuditOperation.update
            ? [
                l10n.securityLogMessageCustom23, // Campo
                l10n.securityLogMessageCustom24, // Prima
                l10n.securityLogMessageCustom25, // Dopo
              ]
            : [
                l10n.securityLogMessageCustom23, // Campo
                l10n.securityLogMessageCustom26, // Valore
              ],
        fields: [
          for (final field in row.detailFields)
            row.operation == AuditOperation.update
                ? [
                    field,
                    _value(row.oldData?[field]),
                    _value(row.newData?[field]),
                  ]
                : [field, _value((row.newData ?? row.oldData)?[field])],
        ],
        transactionLabel: l10n.securityLogMessageCustom33,
        closeLabel: l10n.securityLogMessageCustom35,
      ),
    );
    if (showTransaction == true && mounted) {
      // tutte le operazioni della stessa transazione, senza altri filtri
      // che potrebbero nasconderne una parte (il periodo resta)
      _update(() {
        _txId = row.txId;
        _user = null;
        _member = null;
        _item = null;
        _table = null;
        _operation = null;
        _resetKey++;
        final day = DateTime(row.ts.year, row.ts.month, row.ts.day);
        if (day.isBefore(_from)) _from = day;
        if (day.isAfter(_to)) _to = day;
      });
    }
  }

  Widget _exportButton(Responsive screen) {
    final enabled = !_exporting && !_loading && _rows.isNotEmpty;
    final icon = _exporting
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.file_download_outlined);
    final label = l10n.securityLogMessageCustom46; // Esporta Excel
    if (screen.isMobile) {
      return IconButton(
        tooltip: label,
        onPressed: enabled ? _exportExcel : null,
        icon: icon,
      );
    }
    return FilledButton.icon(
      onPressed: enabled ? _exportExcel : null,
      icon: icon,
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = context.responsive;
    return BasePage(
      title: l10n.securityLogMessageCustom1, // Log / trace
      subtitle: l10n.securityLogMessageCustom2,
      showBackButton: true,
      backRoute: '/security',
      actions: [
        _exportButton(screen),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilters(screen),
          const SizedBox(height: 16),
          Expanded(child: _buildResults(screen)),
        ],
      ),
    );
  }
}

// ── campo data (sola lettura, apre il calendario) ─────────────────────────

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(value),
      ),
    );
  }
}

// ── campo di ricerca con elenco (utente, atleta, gara) ─────────────────

class _LookupField extends StatefulWidget {
  const _LookupField({
    super.key,
    required this.label,
    required this.hint,
    required this.options,
    required this.clearTooltip,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final List<AuditLookup> options;
  final String clearTooltip;
  final ValueChanged<AuditLookup?> onChanged;

  @override
  State<_LookupField> createState() => _LookupFieldState();
}

class _LookupFieldState extends State<_LookupField> {
  AuditLookup? _selected;

  Iterable<AuditLookup> _filter(TextEditingValue value) {
    final words = value.text
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const [];
    return widget.options
        .where((o) {
          final text = '${o.label} ${o.detail ?? ''}'.toLowerCase();
          return words.every(text.contains);
        })
        .take(30);
  }

  void _select(AuditLookup? value) {
    if (_selected?.id == value?.id) return;
    setState(() => _selected = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<AuditLookup>(
      optionsBuilder: _filter,
      displayStringForOption: (o) => o.label,
      onSelected: _select,
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300, maxWidth: 360),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options.elementAt(index);
                return ListTile(
                  dense: true,
                  title: Text(option.label),
                  subtitle: option.detail == null || option.detail!.isEmpty
                      ? null
                      : Text(option.detail!),
                  onTap: () => onSelected(option),
                );
              },
            ),
          ),
        ),
      ),
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            isDense: true,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: widget.clearTooltip,
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      controller.clear();
                      _select(null);
                    },
                  ),
          ),
          onChanged: (text) {
            // testo modificato a mano: la scelta precedente non vale più
            if (_selected != null && text != _selected!.label) _select(null);
            setState(() {}); // mostra / nasconde la X
          },
        );
      },
    );
  }
}

// ── finestra di dettaglio ──────────────────────────────────────────────────

class _AuditDetailDialog extends StatelessWidget {
  const _AuditDetailDialog({
    required this.row,
    required this.title,
    required this.meta,
    required this.fieldsHeader,
    required this.fields,
    required this.transactionLabel,
    required this.closeLabel,
  });

  final AuditLogModel row;
  final String title;
  final List<(String, String)> meta;
  final List<String> fieldsHeader;
  final List<List<String>> fields;
  final String transactionLabel;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = BorderSide(color: theme.colorScheme.outlineVariant);
    Widget cell(String text, {bool bold = false}) => Padding(
      padding: const EdgeInsets.all(8),
      child: SelectableText(
        text,
        style: bold
            ? theme.textTheme.labelLarge
            : theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace'),
      ),
    );

    return AlertDialog(
      title: Text(title, style: theme.textTheme.titleMedium),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, value) in meta)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(label, style: theme.textTheme.labelLarge),
                      ),
                      Expanded(child: SelectableText(value)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Table(
                border: TableBorder(
                  horizontalInside: border,
                  top: border,
                  bottom: border,
                ),
                columnWidths: fieldsHeader.length == 3
                    ? const {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(3),
                        2: FlexColumnWidth(3),
                      }
                    : const {0: FlexColumnWidth(2), 1: FlexColumnWidth(5)},
                children: [
                  TableRow(
                    children: [
                      for (final h in fieldsHeader) cell(h, bold: true),
                    ],
                  ),
                  for (final field in fields)
                    TableRow(
                      children: [
                        cell(field.first, bold: true),
                        for (final value in field.skip(1)) cell(value),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.account_tree_outlined),
          label: Text(transactionLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(closeLabel),
        ),
      ],
    );
  }
}
