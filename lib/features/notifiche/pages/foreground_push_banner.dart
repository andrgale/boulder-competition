import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../../core/services/push_notification_service.dart';
import '../../../l10n/app_localizations.dart';

class ForegroundPushBanner extends StatefulWidget {
  const ForegroundPushBanner({
    required this.scaffoldMessengerKey,
    required this.child,
    super.key,
  });

  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;
  final Widget child;

  @override
  State<ForegroundPushBanner> createState() => _ForegroundPushBannerState();
}

class _ForegroundPushBannerState extends State<ForegroundPushBanner> {
  StreamSubscription<RemoteMessage>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = PushNotificationService.instance.foregroundMessages.listen(
      _showForegroundBanner,
    );
  }

  void _showForegroundBanner(RemoteMessage message) {
    final messenger = widget.scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] as String?;
    final body = notification?.body ?? message.data['body'] as String?;
    final text = [
      title,
      body,
    ].whereType<String>().where((value) => value.isNotEmpty).join('\n');
    if (text.isEmpty) return;

    // Notifica legata a una gara: pulsante per aprire la home dell'atleta
    final canOpen = message.data['competition_id'] is String;
    messenger
      ..hideCurrentMaterialBanner()
      ..showMaterialBanner(
        MaterialBanner(
          content: Text(text),
          leading: const Icon(Icons.notifications_active_outlined),
          actions: [
            if (canOpen)
              TextButton(
                onPressed: () {
                  messenger.hideCurrentMaterialBanner();
                  PushNotificationService.instance.openFromNotificationData(
                    message.data,
                  );
                },
                child: Text(
                  AppLocalizations.of(context)?.pushLinkMessageCustom1 ??
                      'Apri',
                ), // 'Apri'
              ),
            TextButton(
              onPressed: messenger.hideCurrentMaterialBanner,
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
