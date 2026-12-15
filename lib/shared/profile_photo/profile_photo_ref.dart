import 'dart:math' as math;
import 'dart:ui' show Rect;

/// Zona della foto profilo mostrata negli avatar (profiles.photo_crop).
///
/// Rettangolo in frazioni (0..1) di larghezza e altezza della foto; in pixel
/// è un quadrato. La foto originale resta intera (serve per ACSI): il
/// ritaglio si applica solo in visualizzazione.
class PhotoCrop {
  const PhotoCrop({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final double x;
  final double y;
  final double w;
  final double h;

  /// Da un rettangolo in coordinate qualsiasi, relativo al rettangolo
  /// [bounds] che rappresenta la foto intera (stesse coordinate).
  factory PhotoCrop.fromRects(Rect crop, Rect bounds) {
    double clamp01(double v) => v.clamp(0.0, 1.0).toDouble();
    final x = clamp01((crop.left - bounds.left) / bounds.width);
    final y = clamp01((crop.top - bounds.top) / bounds.height);
    return PhotoCrop(
      x: x,
      y: y,
      w: math.min(crop.width / bounds.width, 1 - x),
      h: math.min(crop.height / bounds.height, 1 - y),
    );
  }

  /// null se il valore non è un ritaglio valido.
  static PhotoCrop? fromJson(Object? json) {
    if (json is! Map) return null;
    double? read(String key) => (json[key] as num?)?.toDouble();
    final x = read('x');
    final y = read('y');
    final w = read('w');
    final h = read('h');
    if (x == null || y == null || w == null || h == null) return null;
    if (w <= 0 || h <= 0 || x < 0 || y < 0 || x + w > 1.001 || y + h > 1.001) {
      return null;
    }
    return PhotoCrop(x: x, y: y, w: w, h: h);
  }

  Map<String, double> toJson() => {'x': x, 'y': y, 'w': w, 'h': h};

  /// Lo stesso ritaglio in un rettangolo [bounds] (per esempio la foto come
  /// è mostrata a video).
  Rect toRect(Rect bounds) => Rect.fromLTWH(
    bounds.left + x * bounds.width,
    bounds.top + y * bounds.height,
    w * bounds.width,
    h * bounds.height,
  );
}

/// Foto profilo: path nel bucket foto-profilo e zona da mostrare negli avatar.
class ProfilePhotoRef {
  const ProfilePhotoRef(this.path, {this.crop});

  final String path;
  final PhotoCrop? crop;

  /// null se [path] è vuoto.
  static ProfilePhotoRef? fromColumns(Object? path, Object? crop) {
    if (path is! String || path.isEmpty) return null;
    return ProfilePhotoRef(path, crop: PhotoCrop.fromJson(crop));
  }
}
