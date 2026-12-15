import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'photo_face_issue.dart';

/// Area minima del viso rispetto alla foto (foto tessera: il viso occupa
/// buona parte dell'immagine).
const double _minFaceAreaRatio = 0.06;

/// Rotazione massima della testa, in gradi: destra/sinistra (Y),
/// inclinazione laterale (Z), su/giù (X).
const double _maxYaw = 15;
const double _maxRoll = 15;
const double _maxPitch = 20;

/// Sotto questa probabilità l'occhio è considerato chiuso.
const double _minEyeOpenProbability = 0.4;

Future<PhotoFaceCheckResult?> checkIdPhoto(Uint8List bytes) async {
  // ML Kit esiste solo per Android e iOS: su Windows, macOS e Linux niente
  // controllo.
  if (!Platform.isAndroid && !Platform.isIOS) return null;

  Directory? tempDir;
  FaceDetector? detector;
  try {
    // Dimensioni della foto per valutare la grandezza del viso (si usa
    // l'area, che non dipende dall'orientamento EXIF).
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final imageWidth = frame.image.width.toDouble();
    final imageHeight = frame.image.height.toDouble();
    final imageArea = imageWidth * imageHeight;
    frame.image.dispose();
    codec.dispose();
    if (imageArea <= 0) return null;

    // ML Kit legge l'immagine da file.
    tempDir = await Directory.systemTemp.createTemp('id_photo_');
    final file = File('${tempDir.path}/photo');
    await file.writeAsBytes(bytes, flush: true);

    detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, // probabilità occhi aperti
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.05,
      ),
    );
    final faces = await detector.processImage(
      InputImage.fromFilePath(file.path),
    );

    if (faces.isEmpty) {
      return const PhotoFaceCheckResult(issues: [PhotoFaceIssue.noFace]);
    }
    if (faces.length > 1) {
      return const PhotoFaceCheckResult(
        issues: [PhotoFaceIssue.multipleFaces],
      );
    }

    final face = faces.single;
    final issues = <PhotoFaceIssue>[];

    final box = face.boundingBox;
    if (box.width * box.height / imageArea < _minFaceAreaRatio) {
      issues.add(PhotoFaceIssue.faceTooSmall);
    }

    final yaw = face.headEulerAngleY?.abs() ?? 0;
    final roll = face.headEulerAngleZ?.abs() ?? 0;
    final pitch = face.headEulerAngleX?.abs() ?? 0;
    if (yaw > _maxYaw || roll > _maxRoll || pitch > _maxPitch) {
      issues.add(PhotoFaceIssue.notFrontal);
    }

    final leftEye = face.leftEyeOpenProbability;
    final rightEye = face.rightEyeOpenProbability;
    if ((leftEye != null && leftEye < _minEyeOpenProbability) ||
        (rightEye != null && rightEye < _minEyeOpenProbability)) {
      issues.add(PhotoFaceIssue.eyesClosed);
    }
    // Viso in frazioni della foto, per centrare il ritaglio dell'avatar.
    final faceRect = ui.Rect.fromLTRB(
      (box.left / imageWidth).clamp(0.0, 1.0),
      (box.top / imageHeight).clamp(0.0, 1.0),
      (box.right / imageWidth).clamp(0.0, 1.0),
      (box.bottom / imageHeight).clamp(0.0, 1.0),
    );
    return PhotoFaceCheckResult(
      issues: issues,
      faceRect: faceRect.isEmpty ? null : faceRect,
    );
  } catch (error) {
    // Controllo non riuscito: la foto si carica comunque, senza avvisi.
    debugPrint('Controllo foto tessera non riuscito: $error');
    return null;
  } finally {
    await detector?.close();
    try {
      await tempDir?.delete(recursive: true);
    } catch (_) {}
  }
}
