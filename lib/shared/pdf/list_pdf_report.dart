import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Descrizione di un elenco da esportare in PDF: ogni pagina costruisce il
/// proprio [ListPdfReport] a partire dai dati **già filtrati e ordinati** che
/// mostra a video, con gli stessi totalizzatori, e lo passa a [ListPdfBuilder].
///
/// Il modello usa i [Color] di Flutter così la pagina può riusare gli stessi
/// colori dell'interfaccia (bordi, chip, saldi...).

enum ListPdfAlign { left, center, right }

class ListPdfColumn {
  const ListPdfColumn(this.header, {this.flex = 1, this.align = ListPdfAlign.left});

  final String header;

  /// Larghezza relativa della colonna (come i flex della tabella a video).
  final int flex;
  final ListPdfAlign align;
}

class ListPdfCell {
  const ListPdfCell(
    this.text, {
    this.color,
    this.background,
    this.bold = false,
    this.indent = 0,
  });

  final String text;

  /// Rientro a sinistra in punti (es. voci figlie di un elenco ad albero).
  final double indent;

  /// Colore del testo.
  final Color? color;

  /// Sfondo "a chip" dietro al testo (es. tipo socio).
  final Color? background;
  final bool bold;
}

class ListPdfRow {
  const ListPdfRow(this.cells, {this.accent});

  final List<ListPdfCell> cells;

  /// Colore della barra a sinistra della riga (= bordo della card a video).
  final Color? accent;
}

/// Totalizzatore / contatore mostrato in testa all'elenco.
/// Nei totali [foreground] colora il valore (es. saldo rosso / verde);
/// nei contatori [background] / [foreground] sono i colori del chip.
class ListPdfSummary {
  const ListPdfSummary(
    this.label,
    this.value, {
    this.background,
    this.foreground,
  });

  final String label;
  final String value;
  final Color? background;
  final Color? foreground;
}

/// Testi fissi del PDF (localizzati dalla pagina chiamante).
class ListPdfLabels {
  const ListPdfLabels({
    required this.page,
    required this.generatedOn,
    required this.filter,
    required this.empty,
  });

  /// "Pagina {page} di {pages}"
  final String Function(int page, int pages) page;

  /// "Generato il {date}"
  final String Function(String date) generatedOn;

  /// "Filtro: {filter}"
  final String Function(String filter) filter;

  /// Messaggio per elenco vuoto.
  final String empty;
}

class ListPdfReport {
  const ListPdfReport({
    required this.title,
    required this.columns,
    required this.rows,
    this.subtitle,
    this.filters = const [],
    this.totals = const [],
    this.counters = const [],
    this.landscape,
    this.fileBaseName,
    this.emptyMessage,
  });

  /// Titolo del documento (es. titolo pagina - tab).
  final String title;
  final String? subtitle;

  /// Filtri attivi nella pagina (testo di ricerca, anno, stato...): vengono
  /// riportati in testa così il PDF dichiara quali dati contiene.
  final List<String> filters;

  /// Totalizzatori del riquadro totali (stessi della pagina).
  final List<ListPdfSummary> totals;

  /// Contatori "a chip" (es. numero soci per tipo).
  final List<ListPdfSummary> counters;

  final List<ListPdfColumn> columns;
  final List<ListPdfRow> rows;

  /// Orientamento: se null, orizzontale quando le colonne sono più di 7.
  final bool? landscape;

  /// Base del nome file (default: [title]).
  final String? fileBaseName;

  /// Messaggio per elenco vuoto (default: quello generico delle etichette),
  /// per riportare lo stesso testo della pagina.
  final String? emptyMessage;
}

/// Coppia etichetta / valore di una scheda (es. dati anagrafici).
class ListPdfField {
  const ListPdfField(this.label, this.value, {this.fullWidth = false});

  final String label;
  final String value;

  /// Occupa tutta la larghezza (es. note), invece di metà riga.
  final bool fullWidth;
}

/// Documento "scheda": blocco di campi etichetta / valore seguito da più
/// elenchi (sezioni). Ogni sezione è un [ListPdfReport]: il suo [title] fa
/// da intestazione, totali / contatori / colonne / righe come negli elenchi.
/// Le sezioni senza righe non vengono stampate (neanche l'intestazione).
class ListPdfDocument {
  const ListPdfDocument({
    required this.title,
    this.subtitle,
    this.fieldsTitle,
    this.fields = const [],
    this.sections = const [],
    this.fileBaseName,
  });

  final String title;
  final String? subtitle;

  /// Intestazione del blocco campi (es. "Dati anagrafici").
  final String? fieldsTitle;
  final List<ListPdfField> fields;
  final List<ListPdfReport> sections;

  /// Base del nome file (default: [title]).
  final String? fileBaseName;
}

class ListPdfBuilder {
  const ListPdfBuilder._();

  static PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());

  static pw.Alignment _alignment(ListPdfAlign align) => switch (align) {
    ListPdfAlign.left => pw.Alignment.centerLeft,
    ListPdfAlign.center => pw.Alignment.center,
    ListPdfAlign.right => pw.Alignment.centerRight,
  };

  static pw.TextAlign _textAlign(ListPdfAlign align) => switch (align) {
    ListPdfAlign.left => pw.TextAlign.left,
    ListPdfAlign.center => pw.TextAlign.center,
    ListPdfAlign.right => pw.TextAlign.right,
  };

  static Future<Uint8List> build(
    ListPdfReport report, {
    required ListPdfLabels labels,
    String locale = 'it',
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    String generated;
    try {
      generated = DateFormat('dd/MM/yyyy HH:mm', locale).format(DateTime.now());
    } catch (_) {
      generated = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    }

    final landscape = report.landscape ?? report.columns.length > 7;
    final format = landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;
    final hasAccent = report.rows.any((row) => row.accent != null);

    final doc = pw.Document(
      title: report.title,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: format,
        // il default del pacchetto pdf e' 20 pagine: gli elenchi ne hanno di piu'
        maxPages: 2000,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 24),
        header: (context) =>
            _header(report.title, report.subtitle, context),
        footer: (context) => _footer(context, labels, generated),
        build: (context) => [
          _summary(report, labels),
          pw.SizedBox(height: 12),
          if (report.rows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 24),
              child: pw.Center(
                child: pw.Text(
                  report.emptyMessage ?? labels.empty,
                  style: const pw.TextStyle(color: PdfColors.grey700),
                ),
              ),
            )
          else
            _table(report, hasAccent),
        ],
      ),
    );
    return doc.save();
  }

  /// Documento a sezioni (scheda): sempre A4 verticale.
  static Future<Uint8List> buildDocument(
    ListPdfDocument document, {
    required ListPdfLabels labels,
    String locale = 'it',
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    String generated;
    try {
      generated = DateFormat('dd/MM/yyyy HH:mm', locale).format(DateTime.now());
    } catch (_) {
      generated = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    }

    final doc = pw.Document(
      title: document.title,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final sections = document.sections.where((s) => s.rows.isNotEmpty);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        // il default del pacchetto pdf e' 20 pagine: gli elenchi ne hanno di piu'
        maxPages: 2000,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 24),
        header: (context) =>
            _header(document.title, document.subtitle, context),
        footer: (context) => _footer(context, labels, generated),
        build: (context) => [
          if (document.fields.isNotEmpty) ...[
            if (document.fieldsTitle != null)
              _sectionHeading(document.fieldsTitle!),
            _fields(document.fields),
          ],
          for (final section in sections) ...[
            pw.SizedBox(height: 18),
            _sectionHeading(section.title),
            if (section.filters.isNotEmpty ||
                section.totals.isNotEmpty ||
                section.counters.isNotEmpty) ...[
              _summary(section, labels),
              pw.SizedBox(height: 6),
            ],
            _table(section, section.rows.any((row) => row.accent != null)),
          ],
        ],
      ),
    );
    return doc.save();
  }

  /// Titolo di sezione: fascia azzurra tenue su tutta la larghezza con una
  /// barra spessa nel colore del brand a sinistra, così il cambio di sezione
  /// si vede subito anche sfogliando le pagine.
  static const _headingAccent = PdfColor.fromInt(0xFF2878B5); // kBrandColor
  static const _headingBackground = PdfColor.fromInt(0xFFE3EEF7);

  static pw.Widget _sectionHeading(String text) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 6),
    padding: const pw.EdgeInsets.fromLTRB(8, 4, 8, 4),
    decoration: const pw.BoxDecoration(
      color: _headingBackground,
      border: pw.Border(
        left: pw.BorderSide(color: _headingAccent, width: 4),
      ),
    ),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: _headingAccent,
      ),
    ),
  );

  /// Campi etichetta / valore su due coppie per riga; i campi [fullWidth]
  /// (es. note) in fondo, su tutta la larghezza.
  static pw.Widget _fields(List<ListPdfField> fields) {
    const labelStyle = pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700);
    const valueStyle = pw.TextStyle(fontSize: 9.5);
    pw.Widget label(String text) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
      child: pw.Text(text, style: labelStyle),
    );
    pw.Widget value(String text) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
      child: pw.Text(text.isEmpty ? '—' : text, style: valueStyle),
    );

    final half = fields.where((f) => !f.fullWidth).toList();
    final full = fields.where((f) => f.fullWidth).toList();
    const border = pw.TableBorder(
      horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
      bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
    );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Table(
          border: border,
          columnWidths: const {
            0: pw.FlexColumnWidth(2),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(2),
            3: pw.FlexColumnWidth(3),
          },
          children: [
            for (var i = 0; i < half.length; i += 2)
              pw.TableRow(
                verticalAlignment: pw.TableCellVerticalAlignment.middle,
                children: [
                  label(half[i].label),
                  value(half[i].value),
                  label(i + 1 < half.length ? half[i + 1].label : ''),
                  i + 1 < half.length
                      ? value(half[i + 1].value)
                      : pw.SizedBox(),
                ],
              ),
          ],
        ),
        if (full.isNotEmpty)
          pw.Table(
            border: border,
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(8),
            },
            children: [
              for (final field in full)
                pw.TableRow(
                  children: [label(field.label), value(field.value)],
                ),
            ],
          ),
      ],
    );
  }

  static pw.Widget _header(
    String title,
    String? subtitle,
    pw.Context context,
  ) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.only(bottom: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: context.pageNumber == 1 ? 18 : 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (subtitle != null && context.pageNumber == 1)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                subtitle,
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _footer(
    pw.Context context,
    ListPdfLabels labels,
    String generated,
  ) {
    const style = pw.TextStyle(fontSize: 8, color: PdfColors.grey600);
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(labels.generatedOn(generated), style: style),
          pw.Text(
            labels.page(context.pageNumber, context.pagesCount),
            style: style,
          ),
        ],
      ),
    );
  }

  static pw.Widget _summary(ListPdfReport report, ListPdfLabels labels) {
    final children = <pw.Widget>[];

    if (report.filters.isNotEmpty) {
      children.add(
        pw.Text(
          labels.filter(report.filters.join(' · ')),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
        ),
      );
    }

    if (report.totals.isNotEmpty) {
      children.add(
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: pw.BoxDecoration(
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: PdfColors.grey600, width: 1),
          ),
          child: pw.Wrap(
            spacing: 18,
            runSpacing: 2,
            children: [
              for (final total in report.totals)
                pw.RichText(
                  text: pw.TextSpan(
                    style: const pw.TextStyle(fontSize: 10),
                    children: [
                      pw.TextSpan(text: '${total.label}: '),
                      pw.TextSpan(
                        text: total.value,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          color: total.foreground == null
                              ? null
                              : _pdf(total.foreground!),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (report.counters.isNotEmpty) {
      children.add(
        pw.Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final counter in report.counters)
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: counter.background == null
                      ? PdfColors.grey200
                      : _pdf(counter.background!),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Text(
                  '${counter.label}: ${counter.value}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: counter.foreground == null
                        ? PdfColors.black
                        : _pdf(counter.foreground!),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return pw.Wrap(
      spacing: 16,
      runSpacing: 8,
      crossAxisAlignment: pw.WrapCrossAlignment.center,
      children: children,
    );
  }

  static pw.Widget _table(ListPdfReport report, bool hasAccent) {
    const accentWidth = 4.0;
    final offset = hasAccent ? 1 : 0;
    final widths = <int, pw.TableColumnWidth>{
      if (hasAccent) 0: const pw.FixedColumnWidth(accentWidth),
      for (var i = 0; i < report.columns.length; i++)
        i + offset: pw.FlexColumnWidth(report.columns[i].flex.toDouble()),
    };

    final headerRow = pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
      repeat: true,
      children: [
        if (hasAccent) pw.SizedBox(width: accentWidth),
        for (final column in report.columns)
          pw.Container(
            alignment: _alignment(column.align),
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: pw.Text(
              column.header,
              textAlign: _textAlign(column.align),
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
      ],
    );

    final rows = <pw.TableRow>[headerRow];
    for (final row in report.rows) {
      rows.add(
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            if (hasAccent)
              pw.Container(
                width: accentWidth,
                height: 18,
                color: row.accent == null ? null : _pdf(row.accent!),
              ),
            for (var i = 0; i < report.columns.length; i++)
              _cell(
                i < row.cells.length ? row.cells[i] : const ListPdfCell(''),
                report.columns[i].align,
              ),
          ],
        ),
      );
    }

    return pw.Table(
      columnWidths: widths,
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
      ),
      children: rows,
    );
  }

  static pw.Widget _cell(ListPdfCell cell, ListPdfAlign align) {
    final style = pw.TextStyle(
      fontSize: 9,
      fontWeight: cell.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: cell.color == null ? PdfColors.black : _pdf(cell.color!),
    );
    pw.Widget text = pw.Text(
      cell.text,
      style: style,
      textAlign: _textAlign(align),
    );
    if (cell.background != null && cell.text.isNotEmpty) {
      text = pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: pw.BoxDecoration(
          color: _pdf(cell.background!),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: text,
      );
    }
    return pw.Container(
      alignment: _alignment(align),
      padding: pw.EdgeInsets.fromLTRB(4 + cell.indent, 4, 4, 4),
      child: text,
    );
  }
}
