import 'package:firebase_core/firebase_core.dart';

/// Configurazione Firebase per la versione web dell'app atleti.
///
/// I valori si trovano nella console Firebase, progetto
/// "bouldercompetition":
///   - Impostazioni progetto > Generali > Le tue app > app Web
///     (se non esiste: "Aggiungi app" > Web) -> apiKey e appId
///   - Impostazioni progetto > Cloud Messaging > Configurazione web >
///     Certificati Web Push -> "Coppia di chiavi" (vapidKey)
///
/// Non sono segreti: finiscono comunque nel JavaScript pubblicato.
/// apiKey, appId, messagingSenderId e projectId vanno copiati anche in
/// web/firebase-messaging-sw.js.
///
/// Se un valore torna "DA_COMPILARE" le push web si spengono:
/// l'app funziona come prima.
class FirebaseWebConfig {
  FirebaseWebConfig._();

  static const apiKey = 'AIzaSyC54Sk1A8Xy__JYBfwhG3UQZULJs_fUBKA';
  static const appId = '1:628026000616:web:5d0b6333b835e83229f55d';
  static const vapidKey =
      'BJv8MkVHEQxkAogLnX0_FgeOO0e4bxmzp_FVl5I2w0Fk2eDYKs9aRiwX7noHYRo0ygSWTJuVXQWnSPb7YlK5ZNQ';

  static const messagingSenderId = '628026000616';
  static const projectId = 'bouldercompetition';
  static const authDomain = 'bouldercompetition.firebaseapp.com';
  static const storageBucket = 'bouldercompetition.firebasestorage.app';

  static bool get isConfigured =>
      !apiKey.startsWith('DA_') &&
      !appId.startsWith('DA_') &&
      !vapidKey.startsWith('DA_');

  static FirebaseOptions get options => const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    authDomain: authDomain,
    storageBucket: storageBucket,
  );
}
