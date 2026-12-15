import 'dart:convert';
import 'dart:typed_data';

/// Decodifica un file di testo rilevando la codifica:
/// UTF-8 (con/senza BOM), UTF-16 LE/BE (con/senza BOM), fallback Windows-1252.
class TemplateDocTextDecoder {
  static String decode(Uint8List b) {
    String s;

    if (b.length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF) {
      s = utf8.decode(b.sublist(3), allowMalformed: true);
    } else if (b.length >= 2 && b[0] == 0xFF && b[1] == 0xFE) {
      s = _utf16(b, 2, littleEndian: true);
    } else if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) {
      s = _utf16(b, 2, littleEndian: false);
    } else {
      final guess = _guessUtf16WithoutBom(b);
      if (guess != null) {
        s = _utf16(b, 0, littleEndian: guess);
      } else {
        try {
          s = utf8.decode(b); // rigoroso: se fallisce non è UTF-8
        } on FormatException {
          s = _cp1252(b);
        }
      }
    }

    return _normalize(s);
  }

  /// true = LE, false = BE, null = non sembra UTF-16.
  static bool? _guessUtf16WithoutBom(Uint8List b) {
    final n = b.length < 400 ? b.length : 400;
    if (n < 8) return null;
    var evenZeros = 0, oddZeros = 0;
    for (var i = 0; i < n; i++) {
      if (b[i] == 0) {
        if (i.isEven) {
          evenZeros++;
        } else {
          oddZeros++;
        }
      }
    }
    final half = n / 2;
    if (oddZeros > half * 0.3 && evenZeros < half * 0.05) return true;
    if (evenZeros > half * 0.3 && oddZeros < half * 0.05) return false;
    return null;
  }

  static String _utf16(Uint8List b, int start, {required bool littleEndian}) {
    final units = <int>[];
    for (var i = start; i + 1 < b.length; i += 2) {
      units.add(littleEndian ? (b[i] | (b[i + 1] << 8)) : ((b[i] << 8) | b[i + 1]));
    }
    return String.fromCharCodes(units);
  }

  static const Map<int, int> _cp = {
    0x80: 0x20AC, 0x82: 0x201A, 0x83: 0x0192, 0x84: 0x201E, 0x85: 0x2026,
    0x86: 0x2020, 0x87: 0x2021, 0x88: 0x02C6, 0x89: 0x2030, 0x8A: 0x0160,
    0x8B: 0x2039, 0x8C: 0x0152, 0x8E: 0x017D, 0x91: 0x2018, 0x92: 0x2019,
    0x93: 0x201C, 0x94: 0x201D, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014,
    0x98: 0x02DC, 0x99: 0x2122, 0x9A: 0x0161, 0x9B: 0x203A, 0x9C: 0x0153,
    0x9E: 0x017E, 0x9F: 0x0178,
  };

  static String _cp1252(Uint8List b) =>
      String.fromCharCodes(b.map((x) => _cp[x] ?? x));

  /// Garantisce una stringa UTF-16 valida: le surrogate isolate diventano U+FFFD,
  /// i caratteri di controllo (tranne \n \r \t) e i non-caratteri vengono eliminati.
  static String _sanitize(String s) {
    final u = s.codeUnits;
    final out = <int>[];
    for (var i = 0; i < u.length; i++) {
      final c = u[i];
      if (c >= 0xD800 && c <= 0xDBFF) {
        if (i + 1 < u.length && u[i + 1] >= 0xDC00 && u[i + 1] <= 0xDFFF) {
          out
            ..add(c)
            ..add(u[i + 1]);
          i++;
        } else {
          out.add(0xFFFD);
        }
      } else if (c >= 0xDC00 && c <= 0xDFFF) {
        out.add(0xFFFD);
      } else if (c == 0xFFFE || c == 0xFFFF) {
        continue;
      } else if (c < 0x20 && c != 0x0A && c != 0x0D && c != 0x09) {
        continue;
      } else {
        out.add(c);
      }
    }
    return String.fromCharCodes(out);
  }

  static String _normalize(String s) {
    return _sanitize(s)
        .replaceAll('\u0000', '')
        .replaceAll('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        // punti elenco di Word (font Symbol/Wingdings, area uso privato)
        .replaceAll(RegExp(r'[\uF000-\uF0FF]'), '•')
        // carattere "sostitutivo" a inizio riga = punto elenco perso in fase di salvataggio
        .replaceAllMapped(RegExp(r'^\uFFFD[ \t]*', multiLine: true), (_) => '• ');
  }
}