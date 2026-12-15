import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'template_doc_placeholders.dart';

class _FontFamily {
  final pw.Font regular;
  final pw.Font bold;
  const _FontFamily(this.regular, this.bold);
}

/// Formattazione supportata nel testo (per riga):
///   # Titolo   ## Sottotitolo   - elenco puntato
///   **grassetto**   ++sottolineato++
///   {f:Serif}testo{/f}   {f:Serif:14}testo con dimensione{/f}
///   {c:#C62828}testo colorato{/c}
///   <<variabile:30>>  variabile a larghezza fissa (30 caratteri): lo spazio
///                     occupato non dipende dal valore; se il valore è più
///                     lungo viene troncato con "…"
///   [pagina]          da sola su una riga: il testo successivo inizia su
///                     una pagina nuova (es. due documenti in un solo PDF)
class TemplateDocPdfBuilder {
  /// Chiavi dei font selezionabili dall'editor.
  static const List<String> fontKeys = ['Sans', 'Serif', 'Mono'];
  static const String _defaultFont = 'Sans';

  /// Riga che forza l'inizio di una pagina nuova.
  static const String pageBreakToken = '[pagina]';

  /// Gruppi: 1-2 font/dimensione, 3 colore, 4-5 variabile/larghezza fissa.
  static final RegExp _tokenRe = RegExp(
    r'\*\*|\+\+|\{f:(\w+)(?::(\d+(?:\.\d+)?))?\}|\{/f\}'
    r'|\{c:#([0-9A-Fa-f]{6})\}|\{/c\}'
    r'|<<\s*(\w+)\s*:\s*(\d+)\s*>>',
  );

  /// Colori proposti dall'editor (hex senza #).
  static const List<String> colorPalette = [
    '000000', '616161', 'C62828', 'AD1457', '6A1B9A', '283593',
    '1565C0', '00838F', '2E7D32', '9E9D24', 'EF6C00', '4E342E',
  ];

  static Map<String, _FontFamily>? _fontCache;

  static Future<pw.Font> _ttf(String name) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$name'));

  static Future<Map<String, _FontFamily>> _loadFonts() async {
    return _fontCache ??= {
      'Sans': _FontFamily(
        await _ttf('NotoSans-Regular.ttf'),
        await _ttf('NotoSans-Bold.ttf'),
      ),
      'Serif': _FontFamily(
        await _ttf('NotoSerif-Regular.ttf'),
        await _ttf('NotoSerif-Bold.ttf'),
      ),
      'Mono': _FontFamily(
        await _ttf('NotoSansMono-Regular.ttf'),
        await _ttf('NotoSansMono-Bold.ttf'),
      ),
    };
  }

  /// Se [signerLabel] o [signaturePng] sono valorizzati aggiunge il blocco
  /// data + firma (con immagine se [signaturePng] != null, altrimenti riga vuota).
  static Future<Uint8List> build({
    required String testo,
    required List<Uint8List> logos,
    required Map<String, String> values,
    String? signerLabel,
    Uint8List? signaturePng,
  }) async {
    final fonts = await _loadFonts();
    final base = fonts[_defaultFont]!;

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: base.regular, bold: base.bold),
    );

    // le variabili a larghezza fissa <<chiave:N>> restano nel testo e
    // vengono risolte riga per riga in _parseInline
    final resolved = TemplateDocPlaceholders.resolveValues(values);
    final body = TemplateDocPlaceholders.render(testo, resolved);
    final dateStr = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final withSignature = signerLabel != null || signaturePng != null;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ),
        build: (_) => [
          if (logos.isNotEmpty) ...[
            pw.Row(
              mainAxisAlignment: logos.length == 1
                  ? pw.MainAxisAlignment.center
                  : pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: logos
                  .map((b) => pw.Image(pw.MemoryImage(b), height: 50))
                  .toList(),
            ),
            pw.SizedBox(height: 20),
          ],
          ...body.split('\n').map((l) => _line(l, fonts, resolved)),
          if (withSignature) ...[
            pw.SizedBox(height: 32),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Data: $dateStr'),
                pw.Container(
                  width: 220,
                  child: pw.Column(
                    children: [
                      if (signaturePng != null)
                        pw.Image(pw.MemoryImage(signaturePng), height: 60)
                      else
                        pw.SizedBox(height: 60),
                      pw.Divider(thickness: 0.8),
                      pw.Text(signerLabel ?? '',
                          style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _line(
    String raw,
    Map<String, _FontFamily> fonts,
    Map<String, String> values,
  ) {
    final p = raw.trimRight();
    if (p.trim().isEmpty) return pw.SizedBox(height: 8);
    // Salto pagina forzato.
    if (p.trim().toLowerCase() == pageBreakToken) return pw.NewPage();

    if (p.startsWith('## ')) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6, bottom: 4),
        child: _rich(p.substring(3), fonts, values, size: 12.5, allBold: true),
      );
    }
    if (p.startsWith('# ')) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 6),
        child: _rich(p.substring(2), fonts, values, size: 15, allBold: true),
      );
    }
    if (p.startsWith('- ') || p.startsWith('• ')) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(left: 12, bottom: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(width: 10, child: pw.Text('•')),
            pw.Expanded(child: _rich(p.substring(2), fonts, values)),
          ],
        ),
      );
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: _rich(p, fonts, values),
    );
  }

  static pw.Widget _rich(
    String s,
    Map<String, _FontFamily> fonts,
    Map<String, String> values, {
    double size = 10.5,
    bool allBold = false,
  }) {
    return pw.RichText(
      textAlign: allBold ? pw.TextAlign.left : pw.TextAlign.justify,
      text: pw.TextSpan(
        style: pw.TextStyle(
          fontSize: size,
          font: fonts[_defaultFont]!.regular,
        ),
        children: _parseInline(s, fonts, values, allBold, size),
      ),
    );
  }

  static List<pw.InlineSpan> _parseInline(
    String s,
    Map<String, _FontFamily> fonts,
    Map<String, String> values,
    bool allBold,
    double baseSize,
  ) {
    final spans = <pw.InlineSpan>[];
    var boldToggle = false;
    var underline = false;
    var family = _defaultFont;
    double? sizeOverride;
    PdfColor? color;
    var last = 0;

    void addFixed(String key, int chars) {
      final f = fonts[family]!;
      spans.add(_fixedWidthSpan(
        value: values[key] ?? '',
        chars: chars,
        font: (allBold || boldToggle) ? f.bold : f.regular,
        fontSize: sizeOverride ?? baseSize,
        underline: underline,
        color: color,
      ));
    }

    void add(String t) {
      if (t.isEmpty) return;
      final f = fonts[family]!;
      spans.add(pw.TextSpan(
        text: t,
        style: pw.TextStyle(
          font: (allBold || boldToggle) ? f.bold : f.regular,
          fontSize: sizeOverride,
          decoration: underline ? pw.TextDecoration.underline : null,
          color: color,
        ),
      ));
    }

    for (final m in _tokenRe.allMatches(s)) {
      add(s.substring(last, m.start));
      final tok = m.group(0)!;
      if (tok == '**') {
        boldToggle = !boldToggle;
      } else if (tok == '++') {
        underline = !underline;
      } else if (tok == '{/f}') {
        family = _defaultFont;
        sizeOverride = null;
      } else if (tok == '{/c}') {
        color = null;
      } else if (m.group(3) != null) {
        color = PdfColor.fromHex('#${m.group(3)}');
      } else if (m.group(4) != null) {
        addFixed(m.group(4)!, int.parse(m.group(5)!));
      } else {
        final name = m.group(1)!;
        family = fonts.containsKey(name) ? name : _defaultFont;
        final sz = m.group(2);
        sizeOverride = sz == null ? null : double.tryParse(sz);
      }
      last = m.end;
    }
    add(s.substring(last));
    return spans;
  }

  /// Variabile a larghezza fissa: un riquadro largo [chars] cifre del font
  /// corrente, allineato alla linea di base del testo. Il valore che non ci
  /// sta viene troncato con "…", così il layout della riga non cambia.
  static pw.InlineSpan _fixedWidthSpan({
    required String value,
    required int chars,
    required pw.Font font,
    required double fontSize,
    required bool underline,
    PdfColor? color,
  }) {
    final ttf = font is pw.TtfFont ? TtfParser(font.data) : null;
    final descent = ttf == null ? -0.22 : ttf.descent / ttf.unitsPerEm;

    return pw.WidgetSpan(
      baseline: descent * fontSize,
      child: pw.Builder(
        builder: (context) {
          final pdfFont = font.getFont(context);
          double widthOf(String t) =>
              pdfFont.stringMetrics(t).advanceWidth * fontSize;

          final boxWidth = widthOf('0') * chars.clamp(1, 200);
          var text = value;
          if (widthOf(text) > boxWidth) {
            while (text.isNotEmpty && widthOf('$text…') > boxWidth) {
              text = text.substring(0, text.length - 1);
            }
            text = '${text.trimRight()}…';
          }
          return pw.SizedBox(
            width: boxWidth,
            child: pw.Text(
              text,
              maxLines: 1,
              softWrap: false,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                font: font,
                fontSize: fontSize,
                color: color,
                decoration: underline ? pw.TextDecoration.underline : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
