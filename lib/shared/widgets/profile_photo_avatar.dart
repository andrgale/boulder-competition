import 'dart:math' as math;

import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import '../profile_photo/profile_photo_download.dart';
import '../profile_photo/profile_photo_image.dart';
import '../profile_photo/profile_photo_ref.dart';
import 'storage_image.dart';

/// Avatar circolare con la foto del profilo.
///
/// Mostra le iniziali di [name] finché la foto non è disponibile, se non c'è
/// una foto o se l'immagine non si carica. Nell'avatar si vede la zona della
/// foto scelta dal socio (centrata sul viso); toccandolo si apre la foto
/// intera ingrandita in un dialog (con zoom tramite pinch / rotellina).
class ProfilePhotoAvatar extends StatelessWidget {
  const ProfilePhotoAvatar({
    super.key,
    required this.name,
    this.photo,
    this.photoFuture,
    this.radius = 28,
    this.downloadFileName,
  });

  /// Nome usato per calcolare le iniziali del fallback.
  final String name;

  /// Foto (path e ritaglio), se già nota.
  final ProfilePhotoRef? photo;

  /// Foto da leggere (per esempio dal profilo), usata se [photo] è null.
  /// Null o valore null: nessuna foto.
  final Future<ProfilePhotoRef?>? photoFuture;

  final double radius;

  /// Se valorizzato, la foto ingrandita ha il pulsante per scaricare la
  /// foto originale con questo nome file (senza estensione): serve agli
  /// amministratori per caricarla sul sito ACSI.
  final String? downloadFileName;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  Widget _fallback(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
    child: Text(_initials, style: Theme.of(context).textTheme.labelSmall),
  );

  Future<void> _showFullImage(BuildContext context, String path) {
    final screenSize = MediaQuery.sizeOf(context);
    final imageSize = math.min(
      math.min(screenSize.width - 64, screenSize.height - 96),
      900.0,
    );
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: imageSize,
          height: imageSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Image(
                  image: StorageImage(path),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
              if (downloadFileName != null)
                Positioned(
                  top: 0,
                  left: 0,
                  child: IconButton(
                    tooltip: AppLocalizations.of(
                      dialogContext,
                    )!.profilePhotoMessageCustom1, // 'Scarica foto'
                    onPressed: () => downloadProfilePhoto(
                      dialogContext,
                      path: path,
                      baseName: downloadFileName!,
                    ),
                    color: Colors.white,
                    icon: const Icon(Icons.download),
                  ),
                ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(
                    dialogContext,
                  ).closeButtonTooltip,
                  onPressed: () => Navigator.pop(dialogContext),
                  color: Colors.white,
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, ProfilePhotoRef photo) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: () => _showFullImage(context, photo.path),
      customBorder: const CircleBorder(),
      child: ClipOval(
        clipBehavior: Clip.antiAlias,
        child: ProfilePhotoImage(
          photo: photo,
          size: radius * 2,
          placeholder: _fallback(context),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final known = photo;
    if (known != null) {
      return SizedBox.square(
        dimension: radius * 2,
        child: _photo(context, known),
      );
    }
    if (photoFuture == null) return _fallback(context);

    return SizedBox.square(
      dimension: radius * 2,
      child: FutureBuilder<ProfilePhotoRef?>(
        future: photoFuture,
        builder: (context, snapshot) {
          final loaded = snapshot.data;
          if (loaded == null) return _fallback(context);
          return _photo(context, loaded);
        },
      ),
    );
  }
}
