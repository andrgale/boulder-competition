import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/email_template_asset_model.dart';
import '../models/email_template_model.dart';
import '../models/email_template_variable_model.dart';

/// Accesso dati del pannello amministrativo. Tutte le operazioni sono soggette
/// alle policy RLS gia' definite nel progetto Supabase.
class EmailTemplateRepository {
  EmailTemplateRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<EmailTemplateModel>> listTemplates() async {
    final rows = await _client
        .from('email_templates')
        .select()
        .order('template_code')
        .order('language')
        .order('version', ascending: false);
    return (rows as List)
        .map((row) => EmailTemplateModel.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<EmailTemplateVariableModel>> variablesFor(
    String templateId,
  ) async {
    final rows = await _client
        .from('email_template_variables')
        .select()
        .eq('template_id', templateId)
        .order('variable_code');
    return (rows as List)
        .map(
          (row) =>
              EmailTemplateVariableModel.fromMap(row as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<EmailTemplateAssetModel>> assetsFor(String templateId) async {
    final rows = await _client
        .from('email_template_assets')
        .select()
        .eq('template_id', templateId)
        .eq('status', 'ready')
        .order('created_at', ascending: false);
    return (rows as List)
        .map(
          (row) => EmailTemplateAssetModel.fromMap(row as Map<String, dynamic>),
        )
        .toList();
  }

  /// Crea una bozza con versione progressiva. In caso di salvataggi concorrenti
  /// il vincolo SQL (codice, lingua, versione) resta la protezione definitiva.
  Future<EmailTemplateModel> createDraft({
    required String templateCode,
    required String language,
    required String subject,
    required String htmlBody,
    String? description,
  }) async {
    final last = await _client
        .from('email_templates')
        .select('version')
        .eq('template_code', templateCode)
        .eq('language', language)
        .order('version', ascending: false)
        .limit(1)
        .maybeSingle();
    final nextVersion = ((last?['version'] as int?) ?? 0) + 1;

    final row = await _client
        .from('email_templates')
        .insert({
          'template_code': templateCode,
          'language': language,
          'version': nextVersion,
          'status': 'draft',
          'subject': subject,
          'html_body': htmlBody,
          'description': description,
          'is_default': false,
        })
        .select()
        .single();
    return EmailTemplateModel.fromMap(row);
  }

  /// Crea una bozza copiando oggetto, corpo e variabili dal template attivo
  /// [sourceTemplateId] (function SQL duplicate_email_template). Codice,
  /// lingua e descrizione sono quelli indicati dall'utente; la versione e' la
  /// successiva disponibile per (codice, lingua).
  Future<EmailTemplateModel> duplicateTemplate({
    required String sourceTemplateId,
    required String templateCode,
    required String language,
    String? description,
  }) async {
    final row = await _client.rpc(
      'duplicate_email_template',
      params: {
        'p_source_template_id': sourceTemplateId,
        'p_template_code': templateCode,
        'p_language': language,
        'p_description': description,
      },
    );
    return EmailTemplateModel.fromMap(Map<String, dynamic>.from(row as Map));
  }

  Future<EmailTemplateModel> updateDraft({
    required String id,
    required String subject,
    required String htmlBody,
    String? description,
  }) async {
    final row = await _client
        .from('email_templates')
        .update({
          'subject': subject,
          'html_body': htmlBody,
          'description': description,
        })
        .eq('id', id)
        .eq('status', 'draft')
        .select()
        .single();
    return EmailTemplateModel.fromMap(row);
  }

  Future<void> replaceVariables(
    String templateId,
    List<EmailTemplateVariableModel> variables,
  ) async {
    await _client
        .from('email_template_variables')
        .delete()
        .eq('template_id', templateId);

    if (variables.isEmpty) return;
    await _client
        .from('email_template_variables')
        .insert(
          variables
              .map(
                (variable) => {
                  ...variable.toInsertMap(),
                  'template_id': templateId,
                },
              )
              .toList(),
        );
  }

  Future<EmailTemplateModel> getTemplate(String id) async {
    final row = await _client
        .from('email_templates')
        .select()
        .eq('id', id)
        .single();

    return EmailTemplateModel.fromMap(row);
  }

  /// Controlla se la bozza [templateId] si puo' eliminare (function SQL
  /// email_template_eliminabile): solo bozze mai pubblicate, senza altre
  /// versioni per (codice, lingua) e non usate in parametri mail, notifiche
  /// eventi o privacy.
  Future<EmailTemplateDeletability> deletability(String templateId) async {
    final result = await _client.rpc(
      'email_template_eliminabile',
      params: {'p_template_id': templateId},
    );
    return EmailTemplateDeletability.fromMap(
      Map<String, dynamic>.from(result as Map),
    );
  }

  /// Elimina la bozza [templateId]. Il controllo e' ripetuto lato database
  /// (function delete_email_template_draft) che solleva un errore se il
  /// template non e' piu' eliminabile.
  Future<void> deleteDraft(String templateId) async {
    await _client.rpc(
      'delete_email_template_draft',
      params: {'p_template_id': templateId},
    );
  }

  Future<void> publish(String templateId, {required bool isDefault}) {
    return _client.rpc(
      'publish_email_template_version',
      params: {'p_template_id': templateId, 'p_is_default': isDefault},
    );
  }
}

/// Esito di email_template_eliminabile.
class EmailTemplateDeletability {
  const EmailTemplateDeletability({
    required this.deletable,
    this.reason,
    this.references,
  });

  /// Stato iniziale / errore: bottone disattivo.
  const EmailTemplateDeletability.unknown()
    : deletable = false,
      reason = null,
      references = null;

  factory EmailTemplateDeletability.fromMap(Map<String, dynamic> map) {
    return EmailTemplateDeletability(
      deletable: map['eliminabile'] as bool? ?? false,
      reason: map['motivo'] as String?,
      references: map['riferimenti'] as String?,
    );
  }

  final bool deletable;

  /// not_found | not_draft | versions | references
  final String? reason;

  /// Elenco leggibile dei riferimenti ("parametri mail (1), ...").
  final String? references;
}
