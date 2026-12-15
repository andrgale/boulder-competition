import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

class NotificationService {
  final supabase = Supabase.instance.client;

  Future<List<NotificationModel>> getNotifications() async {
    final response = await supabase
        .from('notifications')
        .select()
        .order('codice');

    return response
        .map<NotificationModel>((row) => NotificationModel.fromMap(row))
        .toList();
  }

  Future<void> createNotification({
    required String codice,
    required String notifica,
  }) async {
    await supabase.from('notifications').insert({
      'codice': codice.trim(),
      'notifica': notifica.trim(),
    });
  }

  Future<void> updateNotification({
    required String id,
    required String codice,
    required String notifica,
  }) async {
    await supabase
        .from('notifications')
        .update({'codice': codice.trim(), 'notifica': notifica.trim()})
        .eq('id', id);
  }

  /// Le traduzioni vengono eliminate a cascata (FK on delete cascade).
  Future<void> deleteNotification(String id) async {
    await supabase.from('notifications').delete().eq('id', id);
  }
}
