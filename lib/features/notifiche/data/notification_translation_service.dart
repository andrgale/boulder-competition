import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_translation_model.dart';

class NotificationTranslationService {
  final supabase = Supabase.instance.client;

  /// Lingue supportate dall'app: deve restare allineata ai file .arb (l10n)
  static const supportedLocales = ['it', 'en'];

  Future<List<NotificationTranslationModel>> getTranslations(
    String notificheId,
  ) async {
    final response = await supabase
        .from('notifications_translation')
        .select()
        .eq('notifiche_id', notificheId)
        .order('locale');

    return response
        .map<NotificationTranslationModel>(
          (row) => NotificationTranslationModel.fromMap(row),
        )
        .toList();
  }

  Future<void> createTranslation({
    required String notificheId,
    required String locale,
    required String notifiche,
  }) async {
    await supabase.from('notifications_translation').insert({
      'notifiche_id': notificheId,
      'locale': locale.trim(),
      'notifiche': notifiche.trim(),
    });
  }

  Future<void> updateTranslation({
    required String id,
    required String locale,
    required String notifiche,
  }) async {
    await supabase
        .from('notifications_translation')
        .update({'locale': locale.trim(), 'notifiche': notifiche.trim()})
        .eq('id', id);
  }

  Future<void> deleteTranslation(String id) async {
    await supabase.from('notifications_translation').delete().eq('id', id);
  }
}
