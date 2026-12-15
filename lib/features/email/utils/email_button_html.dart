import 'dart:convert';

import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// Dati di un bottone della mail: testo, link fisso e colore.
class EmailButtonData {
  const EmailButtonData({
    required this.text,
    required this.url,
    this.color = kDefaultColor,
  });

  /// Colore predefinito (colore principale dell'app).
  static const kDefaultColor = '#2878B5';

  final String text;
  final String url;

  /// Colore di sfondo, formato #RRGGBB.
  final String color;

  Map<String, dynamic> toJson() => {'text': text, 'url': url, 'color': color};

  String toJsonString() => jsonEncode(toJson());

  factory EmailButtonData.fromJson(Map<String, dynamic> json) =>
      EmailButtonData(
        text: (json['text'] as String?) ?? '',
        url: (json['url'] as String?) ?? '',
        color: normalizeColor(json['color'] as String?),
      );

  factory EmailButtonData.fromJsonString(String value) =>
      EmailButtonData.fromJson(jsonDecode(value) as Map<String, dynamic>);

  static String normalizeColor(String? value) {
    final v = value?.trim() ?? '';
    return RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v) ? v : kDefaultColor;
  }
}

/// Regole sui link ammessi nelle mail, uguali a quelle del filtro di
/// sicurezza di send-template-email: https://, mailto: (solo per i link),
/// oppure una variabile intera {{CODICE}}.
abstract final class EmailLinkRules {
  static final _token = RegExp(r'^\{\{[A-Z][A-Z0-9_]*\}\}$');

  /// Link di un bottone: solo https:// con un dominio.
  static bool isValidButtonUrl(String value) {
    final v = value.trim();
    if (!v.toLowerCase().startsWith('https://')) return false;
    final uri = Uri.tryParse(v);
    return uri != null && uri.host.isNotEmpty && !v.contains(RegExp(r'\s'));
  }

  static bool isAllowedHref(String value) {
    final v = value.trim();
    if (_token.hasMatch(v)) return true;
    final lower = v.toLowerCase();
    return lower.startsWith('https://') || lower.startsWith('mailto:');
  }

  static bool isAllowedSrc(String value) {
    final v = value.trim();
    return _token.hasMatch(v) || v.toLowerCase().startsWith('https://');
  }

  /// Link e immagini non ammessi presenti nell'HTML del template: verrebbero
  /// tolti al momento dell'invio.
  static List<String> invalidLinks(String html) {
    final fragment = html_parser.parseFragment(html);
    final invalid = <String>{};
    for (final element in fragment.querySelectorAll('a[href]')) {
      final href = element.attributes['href'] ?? '';
      if (!isAllowedHref(href)) invalid.add(href);
    }
    for (final element in fragment.querySelectorAll('img[src]')) {
      final src = element.attributes['src'] ?? '';
      if (!isAllowedSrc(src)) invalid.add(src);
    }
    return invalid.toList();
  }
}

/// Conversione del bottone tra editor (elemento "email_button") e HTML.
abstract final class EmailButtonHtml {
  /// Tipo dell'elemento nell'editor (chiave del Delta).
  static const embedType = 'email_button';

  /// Attributi che identificano il bottone nell'HTML salvato (tolti dal
  /// filtro di sicurezza al momento dell'invio).
  static const _marker = 'data-email-button';
  static const _colorAttr = 'data-color';
  static const _placeholderAttr = 'data-email-button-placeholder';

  static const _htmlEscape = HtmlEscape();

  /// HTML del bottone: tabella + link, la forma più compatibile con i
  /// programmi di posta (Outlook compreso).
  static String render(EmailButtonData data) {
    final color = EmailButtonData.normalizeColor(data.color);
    final url = _htmlEscape.convert(data.url.trim());
    final text = _htmlEscape.convert(data.text.trim());
    return '<table $_marker="1" $_colorAttr="$color" cellpadding="0" '
        'cellspacing="0" border="0" style="margin:16px 0;'
        'border-collapse:separate"><tr><td align="center" '
        'style="background-color:$color;border-radius:6px">'
        '<a href="$url" target="_blank" rel="noopener" '
        'style="display:inline-block;padding:12px 24px;color:#ffffff;'
        'background-color:$color;border-radius:6px;text-decoration:none;'
        'font-weight:bold;font-family:Arial,sans-serif;font-size:16px">'
        '$text</a></td></tr></table>';
  }

  /// Segnaposto usato durante la conversione Delta -> HTML (il convertitore
  /// lo racchiude in un paragrafo); [replacePlaceholders] lo sostituisce con
  /// la tabella del bottone.
  static String placeholder(EmailButtonData data) =>
      '<span $_placeholderAttr="'
      '${base64Url.encode(utf8.encode(data.toJsonString()))}"></span>';

  static String replacePlaceholders(String html) {
    if (!html.contains(_placeholderAttr)) return html;
    final fragment = html_parser.parseFragment(html);
    for (final span in fragment.querySelectorAll('span[$_placeholderAttr]')) {
      final raw = span.attributes[_placeholderAttr] ?? '';
      EmailButtonData data;
      try {
        data = EmailButtonData.fromJsonString(
          utf8.decode(base64Url.decode(raw)),
        );
      } catch (_) {
        span.remove();
        continue;
      }
      final table = html_parser.parseFragment(render(data)).nodes.first;
      final parent = span.parent;
      // Il bottone è un blocco: se il paragrafo contiene solo il bottone,
      // la tabella prende il posto del paragrafo.
      if (parent != null &&
          parent.localName == 'p' &&
          parent.text.trim().isEmpty &&
          parent.querySelectorAll('img, a').isEmpty) {
        parent.replaceWith(table);
      } else {
        span.replaceWith(table);
      }
    }
    return fragment.outerHtml;
  }

  /// Bottone letto da una tabella salvata; null se non è un bottone.
  static EmailButtonData? parse(dom.Element element) {
    if (element.localName != 'table' ||
        !element.attributes.containsKey(_marker)) {
      return null;
    }
    final link = element.querySelector('a');
    if (link == null) return null;
    return EmailButtonData(
      text: link.text.trim(),
      url: (link.attributes['href'] ?? '').trim(),
      color: EmailButtonData.normalizeColor(element.attributes[_colorAttr]),
    );
  }
}

/// Riconosce il bottone nell'HTML salvato e lo riporta nell'editor come
/// elemento modificabile (per HtmlToDelta, parametro customBlocks).
class EmailButtonHtmlPart extends CustomHtmlPart {
  @override
  bool matches(dom.Element element) => EmailButtonHtml.parse(element) != null;

  @override
  List<Operation> convert(
    dom.Element element, {
    Map<String, dynamic>? currentAttributes,
  }) {
    final data = EmailButtonHtml.parse(element)!;
    final delta = Delta()
      ..insert({EmailButtonHtml.embedType: data.toJsonString()})
      ..insert('\n');
    return delta.toList();
  }
}
