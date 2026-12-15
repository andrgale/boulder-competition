import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// Variabili dinamiche usate nei template, nel formato `<<variabile>>`.
///
/// Boulder Competition: dati dell'atleta (iscrizione alla gara) e della gara.
/// Sono le stesse variabili della vecchia liberatoria per gara
/// (`{{cognome}}`, ...), convertite in `<<cognome>>` dalla migrazione.
class TemplateDocPlaceholders {
  static const List<String> athleteKeys = [
    'cognome',
    'nome',
    'data_nascita',
    'societa',
    'email',
    'nome_gara',
    'data_gara',
    'tutore',
  ];

  /// Calcolate automaticamente da render() se non fornite ('data' = oggi).
  static const List<String> systemKeys = ['data'];

  static List<String> get keys => [...athleteKeys, ...systemKeys];

  static final RegExp _regex = RegExp(r'<<\s*(\w+)\s*>>');

  /// Variabili sia libere `<<chiave>>` sia a larghezza fissa `<<chiave:N>>`.
  static final RegExp _anyRegex = RegExp(r'<<\s*(\w+)\s*(?::\s*\d+\s*)?>>');

  /// Valori forniti + quelli di sistema calcolati ('data' = oggi).
  static Map<String, String> resolveValues(Map<String, String> values) => {
        'data': DateFormat('dd/MM/yyyy').format(DateTime.now()),
        ...values,
      };

  /// Sostituisce le variabili libere `<<chiave>>`; quelle sconosciute o non
  /// fornite restano invariate. Le variabili a larghezza fissa `<<chiave:N>>`
  /// non vengono toccate: le gestisce il PDF builder.
  static String render(String template, Map<String, String> values) {
    final v = resolveValues(values);
    return template.replaceAllMapped(
      _regex,
      (m) => v[m.group(1)] ?? m.group(0)!,
    );
  }

  /// Testo leggibile a schermo (es. finestra di firma della liberatoria):
  /// variabili sostituite (anche quelle a larghezza fissa) e marcatori di
  /// formattazione tolti.
  static String renderPlain(String template, Map<String, String> values) {
    final v = resolveValues(values);
    final text = template.replaceAllMapped(
      _anyRegex,
      (m) => v[m.group(1)] ?? m.group(0)!,
    );
    return text
        .replaceAll(_fmtRe, '')
        .split('\n')
        .map((line) {
          final t = line.trimLeft();
          if (t.startsWith('## ')) return t.substring(3);
          if (t.startsWith('# ')) return t.substring(2);
          if (t.startsWith('- ')) return '• ${t.substring(2)}';
          if (t == '[pagina]') return '';
          return line;
        })
        .join('\n');
  }

  /// Variabili presenti nel testo ma non previste (probabili refusi).
  static Set<String> unknownKeys(String template) => _anyRegex
      .allMatches(template)
      .map((m) => m.group(1)!)
      .where((k) => !keys.contains(k))
      .toSet();

  static final RegExp _fmtRe = RegExp(
    r'\*\*|\+\+|\{f:\w+(?::\d+(?:\.\d+)?)?\}|\{/f\}'
    r'|\{c:#[0-9A-Fa-f]{6}\}|\{/c\}',
  );

  /// Numeri (1-based) delle righe con marcatori di formattazione non chiusi
  /// o annidati in modo non supportato (es. font dentro font).
  static List<int> unbalancedLines(String template) {
    final bad = <int>[];
    final lines = template.split('\n');
    for (var i = 0; i < lines.length; i++) {
      var bold = false, underline = false, inFont = false, inColor = false;
      var ok = true;
      for (final m in _fmtRe.allMatches(lines[i])) {
        final t = m.group(0)!;
        if (t == '**') {
          bold = !bold;
        } else if (t == '++') {
          underline = !underline;
        } else if (t == '{/f}') {
          if (!inFont) ok = false;
          inFont = false;
        } else if (t == '{/c}') {
          if (!inColor) ok = false;
          inColor = false;
        } else if (t.startsWith('{c:')) {
          if (inColor) ok = false;
          inColor = true;
        } else {
          if (inFont) ok = false;
          inFont = true;
        }
      }
      if (!ok || bold || underline || inFont || inColor) bad.add(i + 1);
    }
    return bad;
  }

  /// Valori di esempio per l'anteprima.
  static const Map<String, String> sampleValues = {
    'cognome': 'ROSSI',
    'nome': 'Mario',
    'data_nascita': '01/01/1990',
    'societa': 'Boulder Club',
    'email': 'mario.rossi@example.com',
    'nome_gara': 'Boulder Contest',
    'data_gara': '15/03/2027',
    'tutore': 'Giuseppe Rossi',
  };

  /// Helper per le pagine che usano il template: prepara la mappa valori.
  static Map<String, String> fromAthlete({
    required String cognome,
    required String nome,
    DateTime? dataNascita,
    String societa = '',
    String email = '',
    String nomeGara = '',
    DateTime? dataGara,
    String tutore = '',
  }) {
    final fmt = DateFormat('dd/MM/yyyy');
    return {
      'cognome': cognome,
      'nome': nome,
      'data_nascita': dataNascita == null ? '' : fmt.format(dataNascita),
      'societa': societa,
      'email': email,
      'nome_gara': nomeGara,
      'data_gara': dataGara == null ? '' : fmt.format(dataGara),
      'tutore': tutore,
    };
  }
}

class TemplateDocLabels {
  /// Valori ammessi da chk_template_doc_tipo (template_doc.tipo).
  static const tipi = ['liberatoria', 'privacy', 'altro'];

  static String tipo(AppLocalizations l, String v) {
    switch (v) {
      case 'liberatoria':
        return l.templateDocMessageCustom10;
      case 'privacy':
        return l.templateDocMessageCustom11;
      default:
        return l.templateDocMessageCustom12;
    }
  }

  static String stato(AppLocalizations l, String v) {
    switch (v) {
      case 'pubblicato':
        return l.templateDocMessageCustom16;
      case 'archiviato':
        return l.templateDocMessageCustom17;
      default:
        return l.templateDocMessageCustom15;
    }
  }
}