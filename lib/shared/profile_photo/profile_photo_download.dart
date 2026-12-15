import 'dart:io';

import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../widgets/storage_image.dart';

/// Salva la foto profilo originale (intera, non il ritaglio dell'avatar),
/// per esempio per caricarla sul sito ACSI. [baseName] diventa il nome del
/// file (caratteri non ammessi sostituiti da _), con l'estensione della foto.
Future<void> downloadProfilePhoto(
  BuildContext context, {
  required String path,
  required String baseName,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    // Stessi byte già scaricati per mostrare la foto (cache), altrimenti
    // li scarica ora.
    final bytes = await StorageImageCache.instance.bytes(
      StorageImage.profilePhotoBucket,
      path,
    );
    final extension = _extension(path);
    final safeName = baseName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9À-ÿ]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = '${safeName.isEmpty ? 'foto' : safeName}.$extension';

    var savedPath = await FilePicker.platform.saveFile(
      dialogTitle: l10n.profilePhotoMessageCustom4, // 'Salva la foto'
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: [extension],
      bytes: bytes, // usato da web, Android e iOS
    );
    if (savedPath == null) return; // annullato

    // Su desktop il picker restituisce solo il percorso: il file va scritto.
    final isDesktop =
        !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);
    if (isDesktop) {
      if (!savedPath.toLowerCase().endsWith('.$extension')) {
        savedPath = '$savedPath.$extension';
      }
      await File(savedPath).writeAsBytes(bytes, flush: true);
    }
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.profilePhotoMessageCustom2)), // Foto salvata
    );
  } catch (error) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.profilePhotoMessageCustom3(error))),
    );
  }
}

/// Estensione dal path Storage (le foto si salvano come jpg, png o webp).
String _extension(String path) {
  final dot = path.lastIndexOf('.');
  final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' => 'jpg',
    'png' => 'png',
    'webp' => 'webp',
    _ => 'jpg',
  };
}
