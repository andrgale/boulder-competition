import 'dart:typed_data';

import 'package:syncfusion_flutter_xlsio/xlsio.dart';

/// Un foglio del file Excel: intestazioni + righe di valori.
/// Valori: DateTime -> data/ora, num -> numero, altro -> testo, null -> vuota.
class ExcelSheetData {
  const ExcelSheetData({
    required this.name,
    required this.headers,
    required this.rows,
    this.columnWidths = const {},
    this.withFilter = true,
  });

  final String name;
  final List<String> headers;
  final List<List<Object?>> rows;

  /// Larghezza (in caratteri) per indice di colonna; le altre si adattano.
  final Map<int, double> columnWidths;

  /// Intestazione bloccata e filtro automatico di Excel sulle colonne.
  final bool withFilter;
}

/// Genera un .xlsx con uno o più fogli tabellari (intestazione in grassetto,
/// prima riga bloccata, filtri automatici).
class SimpleExcelBuilder {
  /// Limite di Excel per il contenuto di una cella.
  static const int _maxCellLength = 32000;

  static Uint8List build(
    List<ExcelSheetData> sheets, {
    String dateTimeFormat = 'dd/mm/yyyy hh:mm:ss',
  }) {
    final workbook = Workbook(sheets.length);
    try {
      for (var s = 0; s < sheets.length; s++) {
        final data = sheets[s];
        final sheet = workbook.worksheets[s];
        sheet.name = data.name;

        for (var c = 0; c < data.headers.length; c++) {
          sheet.getRangeByIndex(1, c + 1).setText(data.headers[c]);
        }
        final header = sheet.getRangeByIndex(1, 1, 1, data.headers.length);
        header.cellStyle.bold = true;
        header.cellStyle.backColor = '#E8EAF6';

        for (var r = 0; r < data.rows.length; r++) {
          final values = data.rows[r];
          for (var c = 0; c < values.length; c++) {
            final value = values[c];
            if (value == null) continue;
            final cell = sheet.getRangeByIndex(r + 2, c + 1);
            if (value is DateTime) {
              cell.setDateTime(value);
              cell.numberFormat = dateTimeFormat;
            } else if (value is num) {
              cell.setNumber(value.toDouble());
            } else {
              var text = value.toString();
              if (text.length > _maxCellLength) {
                text = '${text.substring(0, _maxCellLength)}…';
              }
              cell.setText(text);
            }
          }
        }

        for (var c = 0; c < data.headers.length; c++) {
          final width = data.columnWidths[c];
          if (width != null) {
            sheet.getRangeByIndex(1, c + 1).columnWidth = width;
          } else {
            sheet.autoFitColumn(c + 1);
          }
        }

        if (data.withFilter && data.headers.isNotEmpty) {
          sheet.getRangeByIndex(2, 1).freezePanes();
          if (data.rows.isNotEmpty) {
            sheet.autoFilters.filterRange = sheet.getRangeByIndex(
              1,
              1,
              data.rows.length + 1,
              data.headers.length,
            );
          }
        }
      }
      return Uint8List.fromList(workbook.saveAsStream());
    } finally {
      workbook.dispose();
    }
  }
}
