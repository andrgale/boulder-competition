import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/athlete_device_model.dart';

/// Dispositivi degli atleti. La tabella user_devices mostra a ogni utente solo i
/// propri (RLS): si passa dalla funzione elenco_dispositivi_atleti(), riservata
/// al permesso security.admin.
class AthleteDeviceService {
  AthleteDeviceService({SupabaseClient? client})
    : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  Future<List<AthleteDeviceModel>> fetchAll() async {
    final rows = await _db.rpc('elenco_dispositivi_atleti') as List<dynamic>;
    return rows
        .map((row) => AthleteDeviceModel.fromMap(row as Map<String, dynamic>))
        .toList();
  }
}
