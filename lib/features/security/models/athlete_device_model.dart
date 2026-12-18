/// Tipo di telefono restituito da elenco_dispositivi_atleti().
enum AthleteDeviceType {
  ios,
  android,
  iosAndroid,
  web;

  static AthleteDeviceType fromDb(String value) => switch (value) {
    'ios' => ios,
    'android' => android,
    'ios_android' => iosAndroid,
    _ => web,
  };
}

/// Atleta con almeno un dispositivo registrato in user_devices.
class AthleteDeviceModel {
  const AthleteDeviceModel({
    required this.profileId,
    required this.cognome,
    required this.nome,
    required this.type,
    required this.lastSeenAt,
  });

  final String profileId;
  final String cognome;
  final String nome;
  final AthleteDeviceType type;

  /// Ultimo accesso (ora locale) tra tutti i dispositivi dell'atleta.
  final DateTime lastSeenAt;

  factory AthleteDeviceModel.fromMap(Map<String, dynamic> map) =>
      AthleteDeviceModel(
        profileId: map['profile_id'] as String,
        cognome: map['cognome'] as String,
        nome: map['nome'] as String,
        type: AthleteDeviceType.fromDb(map['telefono'] as String),
        lastSeenAt: DateTime.parse(map['ultimo_accesso'] as String).toLocal(),
      );
}
