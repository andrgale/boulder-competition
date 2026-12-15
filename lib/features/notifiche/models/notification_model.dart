class NotificationModel {
  final String id;
  final String codice;
  final String notifica;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.codice,
    required this.notifica,
    required this.createdAt,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] as String,
      codice: map['codice'] as String,
      notifica: map['notifica'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {'codice': codice, 'notifica': notifica};
  }

  Map<String, dynamic> toUpdateMap() {
    return {'codice': codice, 'notifica': notifica};
  }
}
