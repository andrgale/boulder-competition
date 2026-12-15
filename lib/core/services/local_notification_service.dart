import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Configurazione delle notifiche di sistema (flutter_local_notifications).
///
/// Su Android crea il canale [channelId] con importanza alta: FCM lo usa per
/// le notifiche ricevute con l'app in background/chiusa (vedi meta-data
/// default_notification_channel_id nell'AndroidManifest e channel_id inviato
/// dalla Edge Function send-push-notification). Con l'importanza alta la
/// notifica compare come banner a comparsa, oltre a suono e icona.
///
/// Nota: l'importanza di un canale già creato non si può più cambiare;
/// per applicare una modifica serve un nuovo id o reinstallare l'app.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  /// Deve coincidere con AndroidManifest.xml e con la Edge Function.
  static const channelId = 'notifiche_club';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// [onTap]: tocco su una notifica mostrata dal plugin (payload).
  Future<void> init({void Function(String? payload)? onTap}) async {
    if (_initialized || !_supportsPlatform) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) =>
          onTap?.call(response.payload),
    );

    final isItalian =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode
            .toLowerCase() ==
        'it';
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            isItalian ? 'Notifiche del club' : 'Club notifications',
            description: isItalian
                ? 'Avvisi del club: tesseramenti, acquisti, eventi'
                : 'Club updates: memberships, purchases, events',
            importance: Importance.high,
          ),
        );

    _initialized = true;
  }

  /// Solo Android: su iOS le notifiche in background le mostra già il
  /// sistema e inizializzare il plugin cambierebbe il delegate di
  /// UNUserNotificationCenter usato da firebase_messaging.
  bool get _supportsPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}
