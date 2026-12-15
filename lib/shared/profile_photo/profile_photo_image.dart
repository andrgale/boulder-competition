import 'package:flutter/material.dart';

import '../widgets/storage_image.dart';
import 'profile_photo_ref.dart';

/// Foto profilo quadrata di lato [size]: mostra solo la zona scelta dal
/// socio ([ProfilePhotoRef.crop]); senza ritaglio, il centro della foto.
/// Va messa dentro un ClipOval per l'avatar rotondo.
class ProfilePhotoImage extends StatelessWidget {
  const ProfilePhotoImage({
    super.key,
    required this.photo,
    required this.size,
    required this.placeholder,
  });

  final ProfilePhotoRef photo;
  final double size;

  /// Mostrato finché la foto non è pronta o se non si carica.
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final crop = photo.crop;

    Widget image(double width, double height, BoxFit fit) => Image(
      image: StorageImage.avatar(
        photo.path,
        logicalSize: width,
        devicePixelRatio: dpr,
      ),
      width: width,
      height: height,
      fit: fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? placeholder : child,
      errorBuilder: (_, _, _) => placeholder,
    );

    if (crop == null) {
      return SizedBox.square(
        dimension: size,
        child: image(size, size, BoxFit.cover),
      );
    }

    // La foto intera viene ingrandita in modo che la zona scelta occupi
    // esattamente il quadrato; il resto viene tagliato.
    final fullWidth = size / crop.w;
    final fullHeight = size / crop.h;
    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          minHeight: 0,
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(-crop.x * fullWidth, -crop.y * fullHeight),
            child: image(fullWidth, fullHeight, BoxFit.fill),
          ),
        ),
      ),
    );
  }
}
