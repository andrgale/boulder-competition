import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import 'profile_photo_ref.dart';

/// Scelta della zona della foto profilo da mostrare negli avatar: un cerchio
/// da spostare e ridimensionare sul viso. La foto non viene tagliata: si
/// salva solo la zona ([PhotoCrop]), la foto intera resta per ACSI.
class PhotoCropPage extends StatefulWidget {
  const PhotoCropPage({super.key, required this.bytes, this.faceRect});

  final Uint8List bytes;

  /// Viso trovato dal controllo foto (frazioni 0..1 della foto), se c'è:
  /// il cerchio parte già centrato lì. Altrimenti parte dal centro.
  final Rect? faceRect;

  /// Apre la pagina; null se il socio annulla.
  static Future<PhotoCrop?> show(
    BuildContext context,
    Uint8List bytes, {
    Rect? faceRect,
  }) => Navigator.of(context, rootNavigator: true).push<PhotoCrop>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PhotoCropPage(bytes: bytes, faceRect: faceRect),
    ),
  );

  @override
  State<PhotoCropPage> createState() => _PhotoCropPageState();
}

class _PhotoCropPageState extends State<PhotoCropPage> {
  /// Il cerchio è largo questo multiplo del viso (testa e un po' di spazio).
  static const double _faceZoom = 1.8;

  final _controller = CropController();
  ViewportBasedRect? _imageRect;
  ViewportBasedRect? _cropRect;
  bool _ready = false;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  /// Cerchio iniziale: sul viso se noto, altrimenti al centro della foto.
  ViewportBasedRect _initialRect(
    ViewportBasedRect viewportRect,
    ViewportBasedRect imageRect,
  ) {
    final maxSide = math.min(imageRect.width, imageRect.height);
    final face = widget.faceRect;
    late double side;
    late Offset center;
    if (face == null) {
      side = maxSide * 0.8;
      center = imageRect.center;
    } else {
      final faceOnScreen = Rect.fromLTWH(
        imageRect.left + face.left * imageRect.width,
        imageRect.top + face.top * imageRect.height,
        face.width * imageRect.width,
        face.height * imageRect.height,
      );
      side = math.max(faceOnScreen.width, faceOnScreen.height) * _faceZoom;
      center = faceOnScreen.center;
    }
    side = side.clamp(maxSide * 0.2, maxSide).toDouble();
    final left = (center.dx - side / 2)
        .clamp(imageRect.left, imageRect.right - side)
        .toDouble();
    final top = (center.dy - side / 2)
        .clamp(imageRect.top, imageRect.bottom - side)
        .toDouble();
    return Rect.fromLTWH(left, top, side, side);
  }

  void _confirm() {
    final imageRect = _imageRect;
    final cropRect = _cropRect;
    if (imageRect == null || cropRect == null || imageRect.isEmpty) return;
    Navigator.pop(context, PhotoCrop.fromRects(cropRect, imageRect));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l10n.photoCropMessageCustom1), // 'Centra il viso'
        actions: [
          TextButton(
            onPressed: _ready ? _confirm : null,
            child: Text(
              l10n.photoCropMessageCustom3, // 'Conferma'
              style: TextStyle(
                color: _ready ? Colors.white : Colors.white38,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                l10n.photoCropMessageCustom2,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Crop(
                  image: widget.bytes,
                  controller: _controller,
                  // La foto non si taglia: si salva solo la zona scelta.
                  onCropped: (_) {},
                  withCircleUi: true,
                  baseColor: Colors.black,
                  maskColor: Colors.black.withValues(alpha: 0.6),
                  progressIndicator: const CircularProgressIndicator(),
                  initialRectBuilder: InitialRectBuilder.withBuilder(
                    _initialRect,
                  ),
                  onImageMoved: (rect) => _imageRect = rect,
                  onMoved: (viewportRect, _) => _cropRect = viewportRect,
                  onStatusChanged: (status) {
                    if (!mounted) return;
                    setState(() => _ready = status == CropStatus.ready);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
