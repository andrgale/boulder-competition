import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../l10n/app_localizations.dart';

/// Finestra di anteprima PDF condivisa da tutte le pagine dell'app.
///
/// Stesso comportamento ovunque: titolo + chiusura in alto, anteprima del
/// documento e una sola azione "Scarica PDF" che fa scegliere cartella e nome
/// del file (niente stampa / condivisione / cambio formato).
Future<void> showPdfPreviewDialog(
  BuildContext context, {
  required String title,
  required Uint8List bytes,
  required String fileName,
  String? saveDialogTitle,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _PdfPreviewDialog(
      title: title,
      bytes: bytes,
      fileName: fileName,
      saveDialogTitle: saveDialogTitle,
    ),
  );
}

/// Salva il PDF scegliendo cartella e nome del file.
/// Desktop: la finestra restituisce il percorso e il file viene scritto qui;
/// web / Android / iOS: il file viene salvato da file_picker con i byte.
Future<void> savePdfFile(
  BuildContext context, {
  required Uint8List bytes,
  required String fileName,
  String? dialogTitle,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    var path = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle ?? l10n.pdfMessageCustom3,
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: bytes,
    );
    if (path == null) return; // annullato
    final isDesktop =
        !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);
    if (isDesktop) {
      if (!path.toLowerCase().endsWith('.pdf')) path = '$path.pdf';
      await File(path).writeAsBytes(bytes, flush: true);
    }
    messenger?.showSnackBar(SnackBar(content: Text(l10n.pdfMessageCustom4)));
  } catch (error) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.pdfMessageCustom5(error))),
    );
  }
}

/// Nome file sicuro: `<base>_<aaaammgg>.pdf` con soli caratteri [A-Za-z0-9_].
String pdfFileName(String base, {DateTime? date}) {
  final d = date ?? DateTime.now();
  final stamp =
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
  final safe = base
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '')
      .toLowerCase();
  return '${safe.isEmpty ? 'report' : safe}_$stamp.pdf';
}

class _PdfPreviewDialog extends StatelessWidget {
  const _PdfPreviewDialog({
    required this.title,
    required this.bytes,
    required this.fileName,
    this.saveDialogTitle,
  });

  final String title;
  final Uint8List bytes;
  final String fileName;
  final String? saveDialogTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Dialog(
      child: SizedBox(
        width: 900,
        height: 760,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PdfPreview(
                build: (_) => bytes,
                // niente stampa/condivisione: solo download con scelta
                // della cartella
                allowPrinting: false,
                allowSharing: false,
                actions: [
                  PdfPreviewAction(
                    icon: Tooltip(
                      message: l10n.pdfMessageCustom2,
                      child: const Icon(Icons.download),
                    ),
                    onPressed: (actionContext, _, _) => savePdfFile(
                      actionContext,
                      bytes: bytes,
                      fileName: fileName,
                      dialogTitle: saveDialogTitle,
                    ),
                  ),
                ],
                canChangeOrientation: false,
                canChangePageFormat: false,
                canDebug: false,
                pdfFileName: fileName,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
