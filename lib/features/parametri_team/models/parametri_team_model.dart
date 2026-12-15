/// Parametri della società (tabella parametri_team, una sola riga con
/// singleton = true).
///
/// Rispetto a cycling_administration mancano i campi del tesseramento,
/// degli acquisti e del libro soci, che in Boulder Competition non esistono:
/// le notifiche di apertura/chiusura iscrizioni sono sulla singola gara.
class ParametriTeamModel {
  final String denominazione;

  /// Mittente delle mail (variabile SENDERNAME).
  final String senderName;

  /// Path del logo nel bucket logo-team.
  final String? pathLogo;

  /// Path del PDF dell'informativa privacy nel bucket privacy. Solo
  /// lettura qui: si carica e si toglie con ParametriTeamService
  /// (uploadPrivacyPdf / removePrivacyPdf), non con "Salva".
  final String? pathPrivacy;

  /// Tema predefinito dell'app: 'light', 'dark' o 'system'.
  final String tema;

  const ParametriTeamModel({
    required this.denominazione,
    required this.senderName,
    this.pathLogo,
    this.pathPrivacy,
    this.tema = 'light',
  });

  factory ParametriTeamModel.fromMap(Map<String, dynamic> map) =>
      ParametriTeamModel(
        denominazione: map['denominazione'] as String? ?? '',
        senderName: map['sender_name'] as String? ?? '',
        pathLogo: map['path_logo'] as String?,
        pathPrivacy: map['path_privacy'] as String?,
        tema: map['tema'] as String? ?? 'light',
      );

  Map<String, dynamic> toUpdateMap() => {
    'denominazione': denominazione.trim(),
    'sender_name': senderName.trim(),
    'path_logo': pathLogo,
    'tema': tema,
  };
}
