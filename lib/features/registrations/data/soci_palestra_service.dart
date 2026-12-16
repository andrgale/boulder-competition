import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boulder_competition/core/services/permission_service.dart';

/// Socio della palestra (gym_administrator) con i soli dati che servono
/// per l'iscrizione a una gara.
class SocioPalestra {
  const SocioPalestra({
    required this.id,
    required this.cognome,
    required this.nome,
    this.nrSocio,
    this.sesso,
    this.dataNascita,
    this.email,
    this.cellulare,
    this.comune,
  });

  final String id;
  final int? nrSocio;
  final String cognome;
  final String nome;

  /// 'M', 'F' oppure null.
  final String? sesso;
  final DateTime? dataNascita;
  final String? email;
  final String? cellulare;
  final String? comune;

  factory SocioPalestra.fromMap(Map<String, dynamic> map) {
    String? text(String key) {
      final value = (map[key] as String?)?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    final sesso = text('sesso')?.toUpperCase();
    return SocioPalestra(
      id: map['id'] as String,
      nrSocio: (map['nr_socio'] as num?)?.toInt(),
      cognome: text('cognome') ?? '',
      nome: text('nome') ?? '',
      sesso: sesso == 'M' || sesso == 'F' ? sesso : null,
      dataNascita: DateTime.tryParse(text('data_nascita') ?? ''),
      email: text('email')?.toLowerCase(),
      cellulare: text('cellulare'),
      comune: text('comune'),
    );
  }
}

/// Errori della ricerca soci, da mostrare all'organizzatore.
enum SociPalestraErrore { nonConfigurata, nonAutorizzato, palestra, rete }

class SociPalestraException implements Exception {
  const SociPalestraException(this.errore);
  final SociPalestraErrore errore;
}

/// Ricerca dei soci della palestra tramite la Edge Function soci-palestra
/// (che a sua volta chiama cerca-soci del progetto della palestra: id e
/// segreto dell'integrazione restano lato server).
class SociPalestraService {
  SociPalestraService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const permission = 'soci.palestra.read';
  static const _function = 'soci-palestra';

  static bool? _configurataCache;

  /// true se l'utente può cercare i soci e l'integrazione è configurata
  /// (secret GYM_SOCI_* impostati). Non solleva eccezioni: in caso di errore
  /// il pulsante semplicemente non compare.
  Future<bool> isAvailable() async {
    try {
      if (!await PermissionService.hasPermission(permission)) return false;
      if (_configurataCache != null) return _configurataCache!;
      final response = await _client.functions.invoke(
        _function,
        body: const {'azione': 'stato'},
      );
      final data = response.data;
      _configurataCache = data is Map && data['configurata'] == true;
      return _configurataCache!;
    } catch (_) {
      return false;
    }
  }

  /// Soci attivi il cui cognome/nome contiene tutte le parole di [testo]
  /// (almeno 2 caratteri; al massimo 20 risultati).
  Future<List<SocioPalestra>> search(String testo) async {
    final query = testo.trim();
    if (query.length < 2) return const [];
    try {
      final response = await _client.functions.invoke(
        _function,
        body: {'azione': 'cerca', 'testo': query},
      );
      final data = response.data;
      final list = data is Map ? data['soci'] : null;
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => SocioPalestra.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } on FunctionException catch (error) {
      final code = error.details is Map ? (error.details as Map)['error'] : null;
      throw SociPalestraException(switch (code) {
        'not_configured' => SociPalestraErrore.nonConfigurata,
        'forbidden' || 'unauthorized' => SociPalestraErrore.nonAutorizzato,
        _ => SociPalestraErrore.palestra,
      });
    } catch (_) {
      throw const SociPalestraException(SociPalestraErrore.rete);
    }
  }
}
