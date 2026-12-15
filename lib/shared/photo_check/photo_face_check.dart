/// Controllo della foto tessera (un solo viso, frontale, abbastanza grande,
/// occhi aperti) con ML Kit, solo su Android e iOS.
///
/// [checkIdPhoto] restituisce i problemi trovati (lista vuota se la foto va
/// bene) e la posizione del viso, oppure null se il controllo non è
/// disponibile (web, Windows, macOS, Linux) o non è riuscito: in quel caso
/// la foto si carica senza avvisi.
///
/// Import condizionale: sul web il codice di ML Kit non viene compilato.
library;

export 'photo_face_issue.dart';
export 'photo_face_check_stub.dart'
    if (dart.library.io) 'photo_face_check_mlkit.dart';
