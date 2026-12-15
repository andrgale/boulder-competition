import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ui/responsive.dart';
import '../../l10n/app_localizations.dart';
import 'list_pdf_report.dart';
import 'pdf_preview_dialog.dart';

/// Costruisce il report dai dati attualmente visibili nella pagina.
/// Restituisce null se i dati non sono disponibili (caricamento / errore).
/// Può essere asincrono quando alcune colonne si caricano a parte (es. i
/// ruoli di ogni utente).
typedef ListPdfReportBuilder = FutureOr<ListPdfReport?> Function();

/// Testi fissi del PDF dalle localizzazioni dell'app.
ListPdfLabels listPdfLabelsOf(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return ListPdfLabels(
    page: (page, pages) =>
        l10n.pdfMessageCustom7(page.toString(), pages.toString()),
    generatedOn: l10n.pdfMessageCustom8,
    filter: l10n.pdfMessageCustom9,
    empty: l10n.pdfMessageCustom10,
  );
}

/// Genera il PDF del [report] e lo apre nell'anteprima con "Scarica PDF".
Future<void> openListPdf(BuildContext context, ListPdfReport report) async {
  final labels = listPdfLabelsOf(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final bytes = await ListPdfBuilder.build(
    report,
    labels: labels,
    locale: locale,
  );
  if (!context.mounted) return;
  await showPdfPreviewDialog(
    context,
    title: report.title,
    bytes: bytes,
    fileName: pdfFileName(report.fileBaseName ?? report.title),
  );
}

/// Genera il documento a sezioni (scheda) e lo apre nella stessa anteprima.
Future<void> openListPdfDocument(
  BuildContext context,
  ListPdfDocument document,
) async {
  final labels = listPdfLabelsOf(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final bytes = await ListPdfBuilder.buildDocument(
    document,
    labels: labels,
    locale: locale,
  );
  if (!context.mounted) return;
  await showPdfPreviewDialog(
    context,
    title: document.subtitle == null
        ? document.title
        : '${document.title} - ${document.subtitle}',
    bytes: bytes,
    fileName: pdfFileName(document.fileBaseName ?? document.title),
  );
}

// ---------------------------------------------------------------------------
// Registro dei report per le pagine con più tab
// ---------------------------------------------------------------------------

/// Registro dei builder di report: ogni tab registra il proprio con il suo
/// indice, il pulsante in alto a destra usa quello del tab attivo.
class ListPdfRegistry {
  final Map<int, ListPdfReportBuilder> _builders = {};

  void register(int key, ListPdfReportBuilder builder) =>
      _builders[key] = builder;

  void unregister(int key, ListPdfReportBuilder builder) {
    if (_builders[key] == builder) _builders.remove(key);
  }

  FutureOr<ListPdfReport?> reportFor(int key) => _builders[key]?.call();
}

/// Mette a disposizione un [ListPdfRegistry] al sottoalbero: va posizionato
/// sopra la `BasePage` così sia il pulsante (azioni header) sia i tab lo
/// vedono.
///
/// Se la pagina stessa produce uno dei report (es. il primo tab costruito
/// dallo State della pagina) può creare il proprio [registry] e passarlo qui.
class ListPdfScope extends StatefulWidget {
  const ListPdfScope({super.key, required this.child, this.registry});

  final Widget child;

  /// Registro esterno (opzionale): se null lo scope ne crea uno proprio.
  final ListPdfRegistry? registry;

  static ListPdfRegistry? maybeOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_ListPdfInherited>()
      ?.registry;

  @override
  State<ListPdfScope> createState() => _ListPdfScopeState();
}

class _ListPdfScopeState extends State<ListPdfScope> {
  final _ownRegistry = ListPdfRegistry();

  @override
  Widget build(BuildContext context) => _ListPdfInherited(
    registry: widget.registry ?? _ownRegistry,
    child: widget.child,
  );
}

class _ListPdfInherited extends InheritedWidget {
  const _ListPdfInherited({required this.registry, required super.child});

  final ListPdfRegistry registry;

  @override
  bool updateShouldNotify(_ListPdfInherited oldWidget) =>
      registry != oldWidget.registry;
}

/// Mixin per lo State di un tab (o di una pagina) che si registra nello
/// [ListPdfScope] più vicino.
mixin ListPdfSource<T extends StatefulWidget> on State<T> {
  ListPdfRegistry? _pdfRegistry;

  /// Indice del tab (0 per le pagine senza tab).
  int get pdfKey;

  /// Report dei dati visibili (filtrati) o null se non disponibili.
  FutureOr<ListPdfReport?> buildPdfReport();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = ListPdfScope.maybeOf(context);
    if (!identical(registry, _pdfRegistry)) {
      _pdfRegistry?.unregister(pdfKey, buildPdfReport);
      _pdfRegistry = registry?..register(pdfKey, buildPdfReport);
    }
  }

  @override
  void dispose() {
    _pdfRegistry?.unregister(pdfKey, buildPdfReport);
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Pulsante
// ---------------------------------------------------------------------------

/// Icona "PDF" da mettere in alto a destra (azioni della `BasePage`).
///
/// I PDF servono solo agli amministratori su desktop: su schermo smartphone
/// (Responsive.isMobile) l'icona non viene mostrata.
///
/// - con [onBuild]: usa direttamente il builder passato;
/// - senza [onBuild]: chiede il report al [ListPdfScope], con chiave l'indice
///   del `DefaultTabController` (se presente) oppure 0.
class ListPdfButton extends StatefulWidget {
  const ListPdfButton({super.key, this.onBuild, this.enabled = true});

  final ListPdfReportBuilder? onBuild;
  final bool enabled;

  @override
  State<ListPdfButton> createState() => _ListPdfButtonState();
}

class _ListPdfButtonState extends State<ListPdfButton> {
  bool _busy = false;

  FutureOr<ListPdfReport?> _report() {
    if (widget.onBuild != null) return widget.onBuild!();
    final tabIndex = DefaultTabController.maybeOf(context)?.index ?? 0;
    return ListPdfScope.maybeOf(context)?.reportFor(tabIndex);
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    try {
      final report = await _report();
      if (!mounted) return;
      if (report == null) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.pdfMessageCustom11)),
        );
        return;
      }
      await openListPdf(context, report);
    } catch (error) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.pdfMessageCustom6(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.responsive.isMobile) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip: l10n.pdfMessageCustom1,
      icon: const Icon(Icons.picture_as_pdf_outlined),
      onPressed: widget.enabled ? _generate : null,
    );
  }
}
