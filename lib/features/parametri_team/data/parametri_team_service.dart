import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parametri_team_model.dart';

const kTeamLogoBucket = 'logo-team';

/// Formati ammessi per il logo (allineati al bucket logo-team).
const kTeamLogoMimeTypes = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'png': 'image/png',
  'webp': 'image/webp',
};

/// Dimensione massima del logo (allineata al bucket logo-team).
const kTeamLogoMaxBytes = 1024 * 1024;

/// Bucket pubblico con il PDF dell'informativa privacy del cliente.
const kPrivacyBucket = 'privacy';

/// Dimensione massima del PDF (allineata al bucket privacy).
const kPrivacyPdfMaxBytes = 10 * 1024 * 1024;

class ParametriTeamService {
  ParametriTeamService({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const String _table = 'parametri_team';
  static const String _columns =
      'singleton, denominazione, sender_name, path_logo, path_privacy, tema';

  Future<ParametriTeamModel?> getParametriTeam() async {
    final row = await _supabase
        .from(_table)
        .select(_columns)
        .eq('singleton', true)
        .maybeSingle();
    return row == null ? null : ParametriTeamModel.fromMap(row);
  }

  Future<ParametriTeamModel> updateParametriTeam(
    ParametriTeamModel parametri,
  ) async {
    final row = await _supabase
        .from(_table)
        .update(parametri.toUpdateMap())
        .eq('singleton', true)
        .select(_columns)
        .single();
    return ParametriTeamModel.fromMap(row);
  }

  // ── LOGO ───────────────────────────────────────────────
  /// Carica il logo con un nome univoco (mai sovrascritto) e restituisce il
  /// path da salvare in path_logo.
  Future<String> uploadLogo({
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase();
    final mimeType = kTeamLogoMimeTypes[ext];
    if (mimeType == null) {
      throw ArgumentError.value(extension, 'extension', 'Formato non valido');
    }
    final random = Random.secure();
    final unique = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final path = 'logo/$unique.$ext';
    await _supabase.storage
        .from(kTeamLogoBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
    return path;
  }

  Future<Uint8List> downloadLogo(String path) =>
      _supabase.storage.from(kTeamLogoBucket).download(path);

  /// URL pubblico del logo (bucket pubblico), da usare nell'app.
  String logoPublicUrl(String path) =>
      _supabase.storage.from(kTeamLogoBucket).getPublicUrl(path);

  Future<void> deleteLogo(String path) async {
    await _supabase.storage.from(kTeamLogoBucket).remove([path]);
  }

  // ── INFORMATIVA PRIVACY (PDF) ──────────────────────────
  // A differenza del logo il PDF si salva subito (non con "Salva"): si
  // aggiorna solo path_privacy, gli altri parametri restano come sono.

  static String _uniqueName() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  /// Carica il PDF con un nome nuovo (così il link cambia e nessuno vede una
  /// versione vecchia in cache), lo collega a parametri_team e cancella il
  /// PDF precedente. Restituisce il nuovo path.
  Future<String> uploadPrivacyPdf({
    required Uint8List bytes,
    String? previousPath,
  }) async {
    final path = 'informativa/${_uniqueName()}.pdf';
    await _supabase.storage
        .from(kPrivacyBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'application/pdf',
            upsert: false,
          ),
        );
    try {
      await _supabase
          .from(_table)
          .update({'path_privacy': path})
          .eq('singleton', true);
    } catch (_) {
      // Record non aggiornato: il file appena caricato non serve.
      try {
        await _supabase.storage.from(kPrivacyBucket).remove([path]);
      } catch (_) {}
      rethrow;
    }
    if (previousPath != null && previousPath.isNotEmpty) {
      try {
        await _supabase.storage.from(kPrivacyBucket).remove([previousPath]);
      } catch (_) {}
    }
    return path;
  }

  /// Scollega il PDF da parametri_team e lo cancella dal bucket.
  Future<void> removePrivacyPdf(String path) async {
    await _supabase
        .from(_table)
        .update({'path_privacy': null})
        .eq('singleton', true);
    try {
      await _supabase.storage.from(kPrivacyBucket).remove([path]);
    } catch (_) {}
  }

  /// URL pubblico del PDF (bucket pubblico), da aprire nell'app o nel browser.
  String privacyPublicUrl(String path) =>
      _supabase.storage.from(kPrivacyBucket).getPublicUrl(path);
}
