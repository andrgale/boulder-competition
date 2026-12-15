class NotificationTranslationModel {
  final String id;
  final String notificheId;
  final String locale;
  final String notifiche;
  final DateTime createdAt;

  NotificationTranslationModel({
    required this.id,
    required this.notificheId,
    required this.locale,
    required this.notifiche,
    required this.createdAt,
  });

  factory NotificationTranslationModel.fromMap(Map<String, dynamic> map) {
    return NotificationTranslationModel(
      id: map['id'] as String,
      notificheId: map['notifiche_id'] as String,
      locale: map['locale'] as String,
      notifiche: map['notifiche'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'notifiche_id': notificheId,
      'locale': locale,
      'notifiche': notifiche,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {'locale': locale, 'notifiche': notifiche};
  }
}
