import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/email_variable_catalog_model.dart';

/// Catalogo delle variabili utilizzabili nei template mail (tabella
/// `email_variabili`). Il valore di ogni variabile lo calcola
/// send-template-email a partire dal contesto passato dal chiamante.
class EmailVariableCatalogService {
  EmailVariableCatalogService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<List<EmailVariableCatalogModel>> getCatalog() async {
    final rows = await _supabase
        .from('email_variabili')
        .select()
        .order('ordine')
        .order('codice');
    return rows.map(EmailVariableCatalogModel.fromMap).toList();
  }
}
