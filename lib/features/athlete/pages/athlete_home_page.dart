import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:boulder_competition/core/services/email_service.dart';
import 'package:boulder_competition/features/parametri_team/data/parametri_team_service.dart';
import 'package:boulder_competition/features/security/data/security_profile_service.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/main_smartphone.dart' show bootstrapAppKey;
import 'package:boulder_competition/shared/menu_icons.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:boulder_competition/core/services/push_notification_service.dart';
import 'package:boulder_competition/core/services/biometric_service.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/app_menu.dart';
import '../../../shared/app_info.dart';
import '../../../shared/help/help_button.dart';
import '../../cancellazione_account/pages/member_account_deletion_page.dart';
import '../../../core/services/menu_service.dart';
// import '../../../core/services/locale_override_controller.dart';
import '../../../shared/widgets/shell_user_service.dart';
import '../../../shared/photo_check/photo_face_check.dart';
import '../../../shared/profile_photo/photo_crop_page.dart';
import '../../../shared/profile_photo/profile_photo_image.dart';
import '../../../shared/profile_photo/profile_photo_ref.dart';
import 'package:boulder_competition/shared/widgets/theme_mode_button.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';

enum _ProfilePhotoSource { gallery, camera, jpegFile }

/// Voci della pagina Account.
enum _AccountAction {
  photo,
  password,
  privacy,
  about,
  guide,
  logout,
  delete,
}

/// Query string della home che apre subito il caricamento della foto
/// profilo: /athlete-home?foto=1
const kAthleteHomeRequestPhotoQuery = 'foto';

class AthleteHomePage extends StatefulWidget {
  const AthleteHomePage({super.key, this.requestProfilePhoto = false});

  /// Apre subito il caricamento della foto profilo (lo stesso del menu
  /// Account).
  final bool requestProfilePhoto;

  @override
  State<AthleteHomePage> createState() => _AthleteHomePageState();
}

class _AthleteHomePageState extends State<AthleteHomePage> {
  final _menuService = MenuService();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _shellUserService = ShellUserService();
  final _supabase = Supabase.instance.client;
  late final _profileService = SecurityProfileService(
    _supabase,
    EmailService(_supabase),
  );
  final _imagePicker = ImagePicker();
  late final _parametriService = ParametriTeamService(client: _supabase);
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  bool _loading = true;
  /// Voci della griglia della home (mobile && !mobile_amm).
  List<AppMenu> _menus = [];

  /// Voci del menu a scomparsa Amministrazione (mobile && mobile_amm).
  /// Arrivano solo se assegnate (role_menus) a un ruolo dell'utente: per un
  /// atleta senza ruoli di amministrazione la lista è vuota e il menu non c'è.
  List<AppMenu> _adminMenus = [];
  ShellUser _user = ShellUser.fallback();
  /// Foto profilo (path e zona mostrata nell'avatar).
  Future<ProfilePhotoRef?>? _profilePhoto;
  bool _uploadingProfilePhoto = false;

  /// URL pubblico del logo del team (parametri_team.path_logo); null = logo
  /// non configurato: nessuna immagine.
  String? _logoUrl;

  String? _lastLocale;

  /// Versione della build in uso (mostrata in fondo alla pagina Account).
  String? _appVersion;

  /// Sblocco con biometria: la voce compare solo se il dispositivo la
  /// supporta e ha volto/impronta registrati.
  final _biometric = BiometricService.instance;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    AppInfo.version().then((v) {
      if (mounted) setState(() => _appVersion = v);
    });
    _loadBiometricState();
  }

  Future<void> _loadBiometricState() async {
    final available = await _biometric.isAvailable();
    final enabled = available && await _biometric.isEnabledForCurrentUser();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available;
      _biometricEnabled = enabled;
    });
  }

  /// Interruttore della pagina Account. Per attivare serve una verifica
  /// biometrica riuscita; per disattivare basta il tocco.
  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final ok = await _biometric.enable(l10n.biometricEnableReason);
      if (!mounted) return;
      setState(() => _biometricEnabled = ok);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? l10n.biometricEnabledMessage : l10n.biometricEnableFailed,
          ),
        ),
      );
    } else {
      await _biometric.disable();
      if (mounted) setState(() => _biometricEnabled = false);
    }
  }


  /// La home resta aperta sotto le pagine aperte con push (per esempio il
  /// iscrizione a una gara): tornandoci con /athlete-home?foto=1 GoRouter riusa questa
  /// stessa pagina senza ricaricarla, quindi la richiesta della foto va
  /// avviata anche qui e non solo dopo il primo caricamento.
  @override
  void didUpdateWidget(covariant AthleteHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestProfilePhoto && !oldWidget.requestProfilePhoto) {
      _profilePhotoRequested = false;
      // Non durante il build: il menu si apre dopo il frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loading) _requestProfilePhotoIfNeeded();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (_lastLocale != locale) {
      _lastLocale = locale;
      _load(locale);
    }
  }

  Future<void> _load(String locale) async {
    try {
      final results = await Future.wait([
        _menuService.getMenus(locale: locale),
        _shellUserService.fetchCurrentUser(),
      ]);

      final mobileMenus =
          (results[0] as List<AppMenu>)
              .where((m) => m.visible && m.mobile)
              .toList()
            ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      final loadedMenus = mobileMenus.where((m) => !m.mobileAmm).toList();
      final adminMenus = mobileMenus.where((m) => m.mobileAmm).toList();
      final user = results[1] as ShellUser;

      if (!mounted) return;
      setState(() {
        _menus = loadedMenus;
        _adminMenus = adminMenus;
        _user = user;
        _profilePhoto = user.profileId == null
            ? null
            : _profileService.getProfilePhoto(user.profileId!);
        _loading = false;
      });
      _requestProfilePhotoIfNeeded();
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      setState(() => _loading = false);
    }
    await _loadLogo();
  }

  /// Logo del team dal tab Generali dei parametri. Un errore non blocca la
  /// home: il logo semplicemente non compare.
  Future<void> _loadLogo() async {
    try {
      final parametri = await _parametriService.getParametriTeam();
      final path = parametri?.pathLogo?.trim();
      if (!mounted) return;
      setState(() {
        _logoUrl = path == null || path.isEmpty
            ? null
            : _parametriService.logoPublicUrl(path);
      });
    } catch (e) {
      debugPrint('Logo team non caricato: $e');
    }
  }

  static const _logoSize = 54.0;

  /// Logo del team; nascosto se non è caricato o non si riesce a scaricare.
  Widget _teamLogo(String url) => Image.network(
    url,
    width: _logoSize,
    height: _logoSize,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );

  /// Reset della configurazione cliente (solo build di debug, per i test):
  /// torna alla schermata di attivazione. Stessi testi del gestionale.
  Future<void> _confirmAndResetConfig() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.administrationMessaggeCustom14),
        content: Text(l10n.administrationMessaggeCustom15),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.administrationMessaggeCustom16),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.administrationMessaggeCustom17),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await bootstrapAppKey.currentState?.resetToActivation();
  }

  /// Pagina "Account" (pannello dal basso): foto, tema, password, privacy,
  /// logout ed eliminazione dell'account.
  Future<void> _openAccountSheet() async {
    final action = await showModalBottomSheet<_AccountAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final danger = theme.colorScheme.error;
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text(
                    l10n.memberAccountMessageCustom1, // 'Account'
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(_user.nomeCompleto),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(l10n.memberMessageCustom50), // 'Cambia foto profilo'
                  onTap: () => Navigator.pop(sheetContext, _AccountAction.photo),
                ),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l10n.themeMessageCustom1), // 'Tema'
                  trailing: const ThemeModeButton(),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_reset_outlined),
                  title: Text(l10n.memberAccountMessageCustom2), // 'Cambia password'
                  onTap: () =>
                      Navigator.pop(sheetContext, _AccountAction.password),
                ),
                if (_biometricAvailable)
                  StatefulBuilder(
                    builder: (context, setSheetState) => SwitchListTile(
                      secondary: const Icon(Icons.fingerprint),
                      title: Text(l10n.biometricSettingTitle),
                      subtitle: Text(l10n.biometricSettingSubtitle),
                      value: _biometricEnabled,
                      onChanged: (value) async {
                        await _toggleBiometric(value);
                        if (context.mounted) setSheetState(() {});
                      },
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l10n.memberAccountMessageCustom3), // 'Informativa privacy'
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () =>
                      Navigator.pop(sheetContext, _AccountAction.privacy),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.memberAccountMessageCustom4), // 'Informazioni'
                  onTap: () => Navigator.pop(sheetContext, _AccountAction.about),
                ),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: Text(l10n.helpGuideTooltip), // 'Guida'
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => Navigator.pop(sheetContext, _AccountAction.guide),
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(l10n.memberMessageCustom3), // 'Esci'
                  onTap: () => Navigator.pop(sheetContext, _AccountAction.logout),
                ),
                const Divider(height: 24),
                ListTile(
                  leading: Icon(Icons.person_remove_outlined, color: danger),
                  title: Text(
                    l10n.deleteAccountMessageCustom1, // 'Elimina account'
                    style: TextStyle(color: danger, fontWeight: FontWeight.w600),
                  ),
                  onTap: () => Navigator.pop(sheetContext, _AccountAction.delete),
                ),
                if (_appVersion != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      l10n.memberAccountMessageCustom5(_appVersion!),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _AccountAction.photo:
        await _changeProfilePhoto();
      case _AccountAction.password:
        await context.push(
          '/athlete-change-password',
          extra: {'email': _supabase.auth.currentUser?.email},
        );
      case _AccountAction.privacy:
        await AppInfo.openPrivacy(context);
      case _AccountAction.about:
        await AppInfo.showAbout(context);
      case _AccountAction.guide:
        await HelpGuides.open(context, HelpGuides.smartphone);
      case _AccountAction.logout:
        await _logout();
      case _AccountAction.delete:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const MemberAccountDeletionPage(),
          ),
        );
    }
  }

  Future<void> _logout() async {
    await PushNotificationService.instance.unregisterCurrentDevice();
    // Al logout si disattiva anche lo sblocco con biometria.
    await _biometric.disable();
    await Supabase.instance.client.auth.signOut();
    if (mounted) context.go('/athlete-login');
  }

  String _localizedGreeting(AppLocalizations l10n) {
    final h = DateTime.now().hour;
    if (h < 12) {
      return l10n.memberMessageCustom9; // 'Buongiorno' / 'Good morning'
    }
    if (h < 18) {
      return l10n.memberMessageCustom10; // 'Buon pomeriggio' / 'Good afternoon'
    }
    return l10n.memberMessageCustom11; // 'Buonasera' / 'Good evening'
  }

  Future<_ProfilePhotoSource?>
  _selectProfilePhotoSource() => showModalBottomSheet<_ProfilePhotoSource>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              l10n.memberMessageCustom50, // 'Cambia foto profilo' / 'Change profile photo'
            ),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(
              l10n.memberMessageCustom51, // 'Scegli dalla galleria' / 'Choose from gallery'
            ),
            onTap: () =>
                Navigator.pop(sheetContext, _ProfilePhotoSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(
              l10n.memberMessageCustom52, // 'Scatta una foto' / 'Take a photo'
            ),
            onTap: () =>
                Navigator.pop(sheetContext, _ProfilePhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: Text(
              l10n.memberMessageCustom53, // 'Carica un file JPEG' / 'Upload a JPEG file'
            ),
            onTap: () =>
                Navigator.pop(sheetContext, _ProfilePhotoSource.jpegFile),
          ),
        ],
      ),
    ),
  );

  String? _supportedPhotoMimeType(String filename, String? providedMimeType) {
    final mimeType = providedMimeType?.split(';').first.toLowerCase();
    if (mimeType == 'image/jpeg' ||
        mimeType == 'image/png' ||
        mimeType == 'image/webp') {
      return mimeType;
    }

    final extension = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }

  /// Richiesta della foto (/athlete-home?foto=1): si apre la stessa scelta
  /// del menu Account; se non carica la foto compare il promemoria e la
  /// scelta si riapre una sola volta.
  bool _profilePhotoRequested = false;

  Future<void> _requestProfilePhotoIfNeeded() async {
    if (!widget.requestProfilePhoto || _profilePhotoRequested) return;
    _profilePhotoRequested = true;
    final profileId = _user.profileId;
    if (profileId == null) return;
    // Foto già presente: niente da chiedere.
    if (await _profileService.getProfilePhoto(profileId) != null) return;
    if (await _changeProfilePhoto() || !mounted) return;
    _showMessage(l10n.athleteHomePhotoReminder);
    // 'Carica una foto profilo: aiuta gli organizzatori a riconoscerti'
    await _changeProfilePhoto();
  }

  /// Avviso (non bloccante) se la foto non sembra una foto valida: la foto
  /// si carica comunque.
  Future<void> _showPhotoCheckWarning(List<PhotoFaceIssue> issues) {
    String issueText(PhotoFaceIssue issue) => switch (issue) {
      PhotoFaceIssue.noFace => l10n.memberPhotoCheckMessageCustom3,
      PhotoFaceIssue.multipleFaces => l10n.memberPhotoCheckMessageCustom4,
      PhotoFaceIssue.faceTooSmall => l10n.memberPhotoCheckMessageCustom5,
      PhotoFaceIssue.notFrontal => l10n.memberPhotoCheckMessageCustom6,
      PhotoFaceIssue.eyesClosed => l10n.memberPhotoCheckMessageCustom7,
    };
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
        // 'Foto tessera da verificare'
        title: Text(l10n.memberPhotoCheckMessageCustom1),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.memberPhotoCheckMessageCustom2),
            const SizedBox(height: 8),
            for (final issue in issues)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('• ${issueText(issue)}'),
              ),
            const SizedBox(height: 12),
            Text(l10n.memberPhotoCheckMessageCustom8),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(MaterialLocalizations.of(dialogContext).okButtonLabel),
          ),
        ],
      ),
    );
  }

  /// Restituisce true se la foto è stata caricata.
  Future<bool> _changeProfilePhoto() async {
    final profileId = _user.profileId;
    if (profileId == null || _uploadingProfilePhoto) return false;

    final source = await _selectProfilePhotoSource();
    if (source == null || !mounted) return false;

    setState(() => _uploadingProfilePhoto = true);
    try {
      late Uint8List bytes;
      late String mimeType;

      if (source == _ProfilePhotoSource.jpegFile) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['jpg', 'jpeg'],
          withData: true,
        );
        if (result == null || result.files.isEmpty) return false;
        final file = result.files.single;
        bytes = file.bytes ?? Uint8List(0);
        mimeType = 'image/jpeg';
      } else {
        final photo = await _imagePicker.pickImage(
          source: source == _ProfilePhotoSource.gallery
              ? ImageSource.gallery
              : ImageSource.camera,
          imageQuality: 85,
          maxWidth: 2000,
          maxHeight: 2000,
        );
        if (photo == null) return false;
        bytes = await photo.readAsBytes();
        final detectedMimeType = _supportedPhotoMimeType(
          photo.name,
          photo.mimeType,
        );
        if (detectedMimeType == null) {
          _showMessage(
            l10n.memberMessageCustom56,
          ); // 'Immagine non valida o in formato non supportato' / 'Invalid or unsupported image format'
          return false;
        }
        mimeType = detectedMimeType;
      }

      if (bytes.isEmpty) {
        _showMessage(
          l10n.memberMessageCustom56,
        ); // 'Immagine non valida o in formato non supportato' / 'Invalid or unsupported image format'
        return false;
      }
      // Foto tessera: un solo viso, frontale, abbastanza grande, occhi
      // aperti. Solo Android e iOS (null altrove): è solo un avviso.
      final check = await checkIdPhoto(bytes);
      if (!mounted) return false;
      if (check != null && check.issues.isNotEmpty) {
        await _showPhotoCheckWarning(check.issues);
        if (!mounted) return false;
      }
      // Zona da mostrare nell'avatar: il cerchio parte sul viso trovato dal
      // controllo (se c'è). Annullando non si carica niente.
      final crop = await PhotoCropPage.show(
        context,
        bytes,
        faceRect: check?.faceRect,
      );
      if (crop == null || !mounted) return false;
      await _profileService.saveProfilePhoto(
        profileId: profileId,
        bytes: bytes,
        mimeType: mimeType,
        crop: crop,
      );
      if (!mounted) return true;
      setState(() {
        _profilePhoto = _profileService.getProfilePhoto(profileId);
      });
      _showMessage(
        l10n.memberMessageCustom54,
      ); // 'Foto profilo aggiornata' / 'Profile photo updated'
      return true;
    } catch (error) {
      if (!mounted) return false;
      _showMessage(
        l10n.memberMessageCustom55(
          error,
        ), // 'Errore durante l'aggiornamento della foto: {error}' / 'Error updating profile photo: {error}'
      );
      return false;
    } finally {
      if (mounted) setState(() => _uploadingProfilePhoto = false);
    }
  }

  /// Foto (o iniziali) dell'atleta nella barra in alto. Solo visualizzazione:
  /// la foto si cambia dalla pagina Account.
  Widget _profileAvatar() => FutureBuilder<ProfilePhotoRef?>(
    future: _profilePhoto,
    builder: (context, snapshot) {
      final photo = snapshot.data;
      return ClipOval(
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            fit: StackFit.expand,
            children: [
              photo == null
                  ? _initialsAvatar()
                  : ProfilePhotoImage(
                      photo: photo,
                      size: 52,
                      placeholder: _initialsAvatar(),
                    ),
              // Caricamento della nuova foto (avviato dalla pagina Account).
              if (_uploadingProfilePhoto)
                const ColoredBox(
                  color: Colors.black38,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _initialsAvatar() => CircleAvatar(
    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
    child: Text(
      _user.iniziali,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onPrimaryContainer,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
    ),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Il logo parte sotto la zona della fotocamera anteriore (notch/Dynamic
    // Island): su iPhone il valore fisso di prima lo faceva coprire. La barra
    // si allunga di quanto si abbassa il logo.
    const defaultLogoTop = 44.0;
    final logoTop = math.max(
      defaultLogoTop,
      MediaQuery.paddingOf(context).top + 16,
    );
    final expandedHeight = 180.0 + (logoTop - defaultLogoTop);
    // Fascia in alto con i colori del tema attivo (chiaro / scuro).
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: context.pageBackground(const Color(0xFFEFF6FC)),
      drawer: _adminMenus.isEmpty ? null : _adminDrawer(),
      body: RefreshIndicator(
        onRefresh: () => _load(_lastLocale ?? 'it'),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: expandedHeight,
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              automaticallyImplyLeading: false,
              leading: _adminMenus.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).openAppDrawerTooltip,
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      icon: Icon(Icons.menu, color: colors.onSurface),
                    ),
              actions: [
                IconButton(
                  tooltip: l10n.memberAccountMessageCustom1, // 'Account'
                  onPressed: _openAccountSheet,
                  icon: Icon(
                    Icons.account_circle_outlined,
                    color: colors.onSurface,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  color: colors.surface,
                  child: Stack(
                    children: [
                      if (_logoUrl != null)
                        Positioned(
                          top: logoTop,
                          left: 0,
                          right: 0,
                          child: Center(child: _teamLogo(_logoUrl!)),
                        ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 12,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _profileAvatar(),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _localizedGreeting(l10n),
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    _user.nomeCompleto,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.onSurface,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            /*
            // Pannello di forzatura lingua, visibile SOLO in debug build
            // (mai in release/App Store/Play Store), pensato per i test
            // sui simulatori iOS/Android.
            if (kDebugMode)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(child: _LocaleOverrideSwitcher()),
              ),
            */
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              sliver: _menus.isEmpty
                  ? SliverToBoxAdapter(child: _emptyMenuMessage(l10n))
                  : SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount =
                            (constraints.crossAxisExtent / 180).floor().clamp(
                              2,
                              4,
                            );
                        return SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.5,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _MenuCard(
                              icon: _iconFor(_menus[index].icon),
                              label: _menus[index].label,
                              onTap: () => context.push(_menus[index].route),
                            ),
                            childCount: _menus.length,
                          ),
                        );
                      },
                    ),
            ),
            // Reset configurazione cliente: SOLO in debug build (mai in
            // release/App Store/Play Store), per i test.
            if (kDebugMode)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      icon: const Icon(Icons.restart_alt),
                      label: Text(l10n.administrationMessaggeCustom14),
                      onPressed: _confirmAndResetConfig,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyMenuMessage(AppLocalizations l10n) => Card(
    color: context.tint(Colors.orange),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.orange),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.memberMessageCustom4)),
        ],
      ),
    ),
  );

  IconData _iconFor(String? name) => kMenuIcons[name] ?? Icons.circle;

  // ---------------------------------------------------------------------------
  // Menu a scomparsa Amministrazione (solo ruoli diversi da athlete)
  // ---------------------------------------------------------------------------

  Widget _adminDrawer() => NavigationDrawer(
    selectedIndex: null,
    onDestinationSelected: (index) {
      final route = _adminMenus[index].route;
      _scaffoldKey.currentState?.closeDrawer();
      context.push(route);
    },
    children: [
      _adminDrawerHeader(),
      const SizedBox(height: 12),
      for (final menu in _adminMenus)
        NavigationDrawerDestination(
          icon: Icon(_iconFor(menu.icon)),
          label: Text(menu.label),
        ),
      const SizedBox(height: 12),
    ],
  );

  Widget _adminDrawerHeader() => Container(
    // NavigationDrawer applica già la SafeArea in alto (notch / status bar).
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF2878B5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        FutureBuilder<ProfilePhotoRef?>(
          future: _profilePhoto,
          builder: (context, snapshot) {
            final photo = snapshot.data;
            return ClipOval(
              child: SizedBox(
                width: 48,
                height: 48,
                child: photo == null
                    ? _initialsAvatar()
                    : ProfilePhotoImage(
                        photo: photo,
                        size: 48,
                        placeholder: _initialsAvatar(),
                      ),
              ),
            );
          },
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _user.nomeCompleto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.memberMessageCustom57, // 'Amministrazione'
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBackground,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.softBorder),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.brandSoftBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: context.brandOnSurface, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/*
/// Pannello compatto e collassabile per forzare la lingua dell'app
/// durante i test sui simulatori/emulatori. Non viene mai costruito
/// in release build grazie al controllo `kDebugMode` nella build principale.
class _LocaleOverrideSwitcher extends StatelessWidget {
  const _LocaleOverrideSwitcher();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: localeOverrideNotifier,
      builder: (context, currentOverride, _) {
        final l10n = AppLocalizations.of(context)!;
        return Card(
          elevation: 0,
          color: Colors.orange.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.orange.shade200),
          ),
          clipBehavior: Clip.antiAlias,
          child: Theme(
            // rimuove i divider di default dell'ExpansionTile per un look più pulito
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              leading: const Icon(
                Icons.translate,
                size: 20,
                color: Colors.orange,
              ),
              title: Text(
                l10n.administrationMessaggeCustom21, // 'Forza lingua (solo test)'
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                currentOverride == null
                    ? l10n
                          .administrationMessaggeCustom22 // 'Lingua attuale: automatica'
                    : l10n.administrationMessaggeCustom23(
                        currentOverride.languageCode.toUpperCase(),
                      ),
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(
                        l10n.administrationMessaggeCustom24,
                        style: const TextStyle(
                          fontSize: 11,
                        ), // era il default ~14
                      ),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize
                          .shrinkWrap, // riduce il padding tap
                      labelPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                      ), // meno spazio interno
                      selected: currentOverride == null,
                      onSelected: (_) => LocaleOverrideController.set(null),
                    ),
                    ...AppLocalizations.supportedLocales.map((locale) {
                      final selected =
                          currentOverride?.languageCode == locale.languageCode;
                      return ChoiceChip(
                        label: Text(
                          locale.languageCode.toUpperCase(),
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                        selected: selected,
                        onSelected: (_) => LocaleOverrideController.set(locale),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
*/
