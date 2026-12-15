import 'dart:ui' show Rect;

/// Problemi della foto tessera rilevati dal controllo del viso.
enum PhotoFaceIssue {
  /// Nessun viso riconosciuto.
  noFace,

  /// Più di un viso nella foto.
  multipleFaces,

  /// Viso troppo piccolo rispetto alla foto (persona lontana).
  faceTooSmall,

  /// Testa girata o inclinata.
  notFrontal,

  /// Occhi (o un occhio) chiusi.
  eyesClosed,
}

/// Esito del controllo della foto tessera.
class PhotoFaceCheckResult {
  const PhotoFaceCheckResult({required this.issues, this.faceRect});

  /// Problemi trovati; vuoto se la foto va bene.
  final List<PhotoFaceIssue> issues;

  /// Posizione del viso (se ce n'è uno solo) in frazioni 0..1 di
  /// larghezza e altezza della foto: serve a centrare il ritaglio.
  final Rect? faceRect;
}
