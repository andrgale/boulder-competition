import '../../../l10n/app_localizations.dart';

/// Funzionalità note che leggono `parametri_doc` e/o `parametri_mail`.
/// (In Boulder Competition non c'è `parametri_privacy`: i consensi privacy
/// non si registrano, c'è solo l'informativa.)
///
/// La chiave va salvata in `parametri_doc.pagina_function`. Per le pagine con
/// più azioni si usa il suffisso `.azione` (es. `.new`, `.edit`); per le edge
/// function si usa il nome della funzione (es. `import_competition_csv`).
/// Quando una nuova pagina o funzione diventa parametrica, aggiungerla qui
/// così compare tra i suggerimenti del form di configurazione.
class ParametriDocFunction {
  const ParametriDocFunction(
    this.key,
    this._label, {
    this.supportsUpload = true,
    this.supportsDocuments = true,
    this.supportsMail = true,
    this.supportsPrivacy = false,
  });

  final String key;
  final String Function(AppLocalizations l10n) _label;

  /// La funzionalità genera PDF da `parametri_doc`.
  final bool supportsDocuments;

  /// La funzionalità invia mail da `parametri_mail`.
  final bool supportsMail;

  /// La funzionalità registra privacy da `parametri_privacy`.
  final bool supportsPrivacy;

  /// false se la funzionalità non ha un archivio documenti in cui caricare
  /// i PDF: il flag upload viene ignorato.
  final bool supportsUpload;

  String label(AppLocalizations l10n) => _label(l10n);
}

abstract final class ParametriDocFunctions {
  /// Nuovo utente creato dall'amministratore (profile_form_page.dart):
  /// mail con le credenziali.
  static const profileFormNew = 'profile_form.new';

  /// Auto-registrazione dall'app atleti (athlete_registration_page.dart).
  /// La mail è autorizzata da un token emesso da create-athlete-user per
  /// ogni template configurato.
  static const athleteRegistration = 'athlete_registration_page';

  /// Password dimenticata dall'app atleti (athlete_login_page.dart): mail
  /// con la password provvisoria, inviata dalla edge function
  /// reset-athlete-password.
  static const athleteLoginResetPassword = 'athlete_login.reset_password';

  /// Iscrizione a una gara fatta dall'atleta dall'app
  /// (athlete_competition_registration_page.dart): mail di conferma.
  static const athleteCompetitionRegistration =
      'athlete_competition_registration';

  /// Iscrizione a una gara inserita dal gestionale
  /// (registration_form_page.dart): mail di benvenuto all'atleta.
  static const registrationFormNew = 'registration_form.new';

  /// Import iscritti da CSV (edge function import_competition_csv): mail di
  /// benvenuto agli atleti importati, se richiesta.
  static const importCompetitionCsv = 'import_competition_csv';

  static final List<ParametriDocFunction> all = [
    ParametriDocFunction(
      profileFormNew,
      (l10n) => l10n.parametriDocMessageCustom44,
      supportsDocuments: false,
    ),
    ParametriDocFunction(
      athleteRegistration,
      (l10n) => l10n.parametriDocBoulderAthleteRegistration,
      supportsDocuments: false,
    ),
    ParametriDocFunction(
      athleteLoginResetPassword,
      (l10n) => l10n.parametriDocMessageCustom49,
      supportsDocuments: false,
      supportsUpload: false,
    ),
    ParametriDocFunction(
      athleteCompetitionRegistration,
      (l10n) => l10n.parametriDocBoulderCompetitionRegistration,
      supportsUpload: false,
    ),
    ParametriDocFunction(
      registrationFormNew,
      (l10n) => l10n.parametriDocBoulderRegistrationForm,
      supportsUpload: false,
    ),
    ParametriDocFunction(
      importCompetitionCsv,
      (l10n) => l10n.parametriDocBoulderImportCsv,
      supportsDocuments: false,
      supportsUpload: false,
    ),
  ];

  /// Funzionalità proposte nel form dei documenti.
  static List<ParametriDocFunction> get withDocuments =>
      all.where((function) => function.supportsDocuments).toList();

  /// Funzionalità proposte nel form delle privacy.
  static List<ParametriDocFunction> get withPrivacy =>
      all.where((function) => function.supportsPrivacy).toList();

  /// Funzionalità proposte nel form delle mail.
  static List<ParametriDocFunction> get withMail =>
      all.where((function) => function.supportsMail).toList();

  static ParametriDocFunction? byKey(String key) {
    for (final function in all) {
      if (function.key == key) return function;
    }
    return null;
  }

  /// Validazione lato client, allineata al check del database.
  static final RegExp keyPattern = RegExp(r'^[a-z0-9][a-z0-9_.\-]{1,99}$');

  /// Descrizione localizzata della funzionalità, null se non è tra quelle note.
  static String? labelOf(AppLocalizations l10n, String key) =>
      byKey(key)?.label(l10n);

  /// Le funzionalità non note (es. edge function) possono caricare.
  static bool supportsUpload(String key) => byKey(key)?.supportsUpload ?? true;

  /// Le funzionalità non note possono inviare mail.
  static bool supportsMail(String key) => byKey(key)?.supportsMail ?? true;
}
