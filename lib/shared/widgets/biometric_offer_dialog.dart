import 'package:boulder_competition/core/services/app_lock_controller.dart';
import 'package:boulder_competition/core/services/biometric_service.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Dopo il login con email e password: propone (una sola volta per utente
/// e dispositivo) di attivare lo sblocco con biometria. Non fa nulla se il
/// dispositivo non ha la biometria o se la proposta è già stata mostrata.
Future<void> offerBiometricUnlock(BuildContext context) async {
  final biometric = BiometricService.instance;
  if (!await biometric.shouldOffer() || !context.mounted) return;
  final l10n = AppLocalizations.of(context)!;

  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.fingerprint, size: 40),
      title: Text(l10n.biometricOfferTitle),
      content: Text(
        l10n.biometricOfferMessage(
          AppLockController.instance.timeout.inMinutes,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.biometricOfferLater),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.biometricOfferEnable),
        ),
      ],
    ),
  );

  // "Non ora" o "Attiva": in ogni caso non si ripropone
  await biometric.markOffered();
  if (accepted != true || !context.mounted) return;

  final enabled = await biometric.enable(l10n.biometricEnableReason);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        enabled ? l10n.biometricEnabledMessage : l10n.biometricEnableFailed,
      ),
    ),
  );
}
