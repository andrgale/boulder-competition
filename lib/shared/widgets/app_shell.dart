import 'dart:typed_data';

import 'package:boulder_competition/core/services/email_service.dart';
import 'package:boulder_competition/features/security/data/security_profile_service.dart';
import 'package:boulder_competition/shared/menu_icons.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/main.dart' show bootstrapAppKey;

import '../../core/models/app_menu.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/menu_service.dart';
import '../../core/ui/responsive.dart';
import '../../core/services/locale_override_controller.dart';
import '../../core/services/theme_mode_controller.dart';
import '../app_info.dart';
import '../help/help_button.dart';
import 'shell_user_service.dart';
import 'brand_text.dart';
import '../profile_photo/photo_crop_page.dart';
import '../profile_photo/profile_photo_image.dart';
import '../profile_photo/profile_photo_ref.dart';
import 'admin_alerts_bell.dart';
import 'search_overlay.dart';
import 'test_environment_badge.dart';

class AppShell extends StatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final menuService = MenuService();
  final shellUserService = ShellUserService();
  final _supabase = Supabase.instance.client;
  late final _profileService = SecurityProfileService(
    _supabase,
    EmailService(_supabase),
  );

  bool loading = true;
  bool _uploadingProfilePhoto = false;

  /// Sblocco con biometria (Touch ID sul Mac, Windows Hello sul PC): la
  /// voce compare solo se il computer la supporta ed è configurata.
  final _biometric = BiometricService.instance;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  List<AppMenu> menus = [];
  ShellUser shellUser = ShellUser.fallback();
  /// Foto profilo (path e zona mostrata nell'avatar).
  Future<ProfilePhotoRef?>? _profilePhoto;

  String? _lastLocale; // per evitare reload inutili

  @override
  void initState() {
    super.initState();
    // NIENTE loadMenus() qui: Localizations non è ancora disponibile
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

  /// Voce del menu profilo. Per attivare serve una verifica riuscita;
  /// per disattivare basta il clic.
  Future<void> _toggleBiometric() async {
    final l10n = AppLocalizations.of(context)!;
    if (_biometricEnabled) {
      await _biometric.disable();
      if (mounted) setState(() => _biometricEnabled = false);
      return;
    }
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final currentLocale = Localizations.localeOf(context).languageCode;

    // primo avvio, oppure cambio lingua a runtime
    if (_lastLocale != currentLocale) {
      _lastLocale = currentLocale;
      loadMenus(currentLocale);
    }
  }

  Future<void> loadMenus(String locale) async {
    try {
      final results = await Future.wait([
        menuService.getMenus(locale: locale),
        shellUserService.fetchCurrentUser(),
      ]);
      if (!mounted) return;

      final responsive = context.responsive;

      var loadedMenus = results[0] as List<AppMenu>;
      final loadedUser = results[1] as ShellUser;
      if (!mounted) return;

      loadedMenus = loadedMenus.where((m) {
        if (!m.visible) return false;
        if (responsive.isMobile) return m.mobile;
        return m.desktop;
      }).toList();
      if (!mounted) return;

      setState(() {
        menus = loadedMenus;
        shellUser = loadedUser;
        _profilePhoto = loadedUser.profileId == null
            ? null
            : _profileService.getProfilePhoto(loadedUser.profileId!);
        loading = false;
      });
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> _uploadProfilePhoto() async {
    final profileId = shellUser.profileId;
    if (profileId == null || _uploadingProfilePhoto) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() => _uploadingProfilePhoto = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg'],
        withData: true,
      );
      if (!mounted) return;
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final Uint8List? bytes = file.bytes;
      final extension = file.extension?.toLowerCase();
      if (bytes == null ||
          bytes.isEmpty ||
          (extension != 'jpg' && extension != 'jpeg')) {
        _showProfilePhotoMessage(l10n.memberMessageCustom56);
        // 'Immagine non valida o in formato non supportato' / 'Invalid or unsupported image format'
        return;
      }

      // Zona da mostrare nell'avatar (la foto resta intera).
      final crop = await PhotoCropPage.show(context, bytes);
      if (crop == null || !mounted) return;
      await _profileService.saveProfilePhoto(
        profileId: profileId,
        bytes: bytes,
        mimeType: 'image/jpeg',
        crop: crop,
      );
      if (!mounted) return;
      setState(() {
        _profilePhoto = _profileService.getProfilePhoto(profileId);
      });
      _showProfilePhotoMessage(l10n.memberMessageCustom54);
      // 'Foto profilo aggiornata' / 'Profile photo updated'
    } catch (error) {
      if (!mounted) return;
      _showProfilePhotoMessage(l10n.memberMessageCustom55(error));
      // 'Errore durante l'aggiornamento della foto: {error}' / 'Error updating profile photo: {error}'
    } finally {
      if (mounted) setState(() => _uploadingProfilePhoto = false);
    }
  }

  /// Foto (o iniziali) dell'utente nella barra laterale. Solo
  /// visualizzazione: la foto si cambia dal menu profilo in alto a destra.
  Widget _profileAvatar(BuildContext context) =>
      FutureBuilder<ProfilePhotoRef?>(
    future: _profilePhoto,
    builder: (context, snapshot) {
      final theme = Theme.of(context);
      final photo = snapshot.data;
      final initials = Text(
        shellUser.iniziali,
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      );
      return CircleAvatar(
        radius: 18,
        backgroundColor: theme.colorScheme.primaryContainer,
        child: _uploadingProfilePhoto
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : photo == null
            ? initials
            : ClipOval(
                child: ProfilePhotoImage(
                  photo: photo,
                  size: 36,
                  placeholder: Center(child: initials),
                ),
              ),
      );
    },
  );

  // ───────────────── MENU PROFILO ─────────────────

  static IconData _themeIcon(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
  };

  String _themeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
    ThemeMode.dark => l10n.themeMessageCustom4,
    ThemeMode.system => l10n.themeMessageCustom5,
    ThemeMode.light => l10n.themeMessageCustom3,
  };

  Future<void> _logout() async {
    // Al logout si disattiva anche lo sblocco con biometria.
    await _biometric.disable();
    await Supabase.instance.client.auth.signOut();
    if (mounted) context.go('/login');
  }

  /// Reset della configurazione cliente: torna alla schermata di attivazione.
  Future<void> _confirmAndResetConfig() async {
    final l10n = AppLocalizations.of(context)!;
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

  /// Menu profilo in alto a destra: stesse voci della pagina Account
  /// dell'app soci; al posto di "Elimina account" ci sono "Forza lingua" e
  /// "Reset configurazione cliente".
  Widget _accountMenu(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, _, _) => ValueListenableBuilder<Locale?>(
        valueListenable: localeOverrideNotifier,
        builder: (context, localeOverride, _) {
          final l10n = AppLocalizations.of(context)!;
          final theme = Theme.of(context);
          final danger = theme.colorScheme.error;
          final userTheme = ThemeModeController.userChoice;
          Widget check(bool selected) => selected
              ? const Icon(Icons.check, size: 18)
              : const SizedBox(width: 18);

          return MenuAnchor(
            menuChildren: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 220),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        shellUser.nomeCompleto,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (shellUser.ruolo.isNotEmpty)
                        Text(
                          shellUser.ruolo,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              MenuItemButton(
                leadingIcon: const Icon(Icons.photo_camera_outlined),
                onPressed: _uploadingProfilePhoto ? null : _uploadProfilePhoto,
                child: Text(l10n.memberMessageCustom50), // 'Cambia foto profilo'
              ),
              SubmenuButton(
                leadingIcon: const Icon(Icons.palette_outlined),
                menuChildren: [
                  MenuItemButton(
                    leadingIcon: const Icon(Icons.groups_outlined),
                    trailingIcon: check(userTheme == null),
                    onPressed: () => ThemeModeController.setUserChoice(null),
                    child: Text(
                      l10n.themeMessageCustom2(
                        _themeLabel(l10n, ThemeModeController.teamDefault),
                      ),
                    ),
                  ),
                  for (final mode in ThemeMode.values)
                    MenuItemButton(
                      leadingIcon: Icon(_themeIcon(mode)),
                      trailingIcon: check(userTheme == mode),
                      onPressed: () => ThemeModeController.setUserChoice(mode),
                      child: Text(_themeLabel(l10n, mode)),
                    ),
                ],
                child: Text(l10n.themeMessageCustom1), // 'Tema'
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.lock_reset_outlined),
                onPressed: () => context.push(
                  '/change-password',
                  extra: {'email': _supabase.auth.currentUser?.email},
                ),
                child: Text(l10n.memberAccountMessageCustom2), // 'Cambia password'
              ),
              if (_biometricAvailable)
                MenuItemButton(
                  leadingIcon: const Icon(Icons.fingerprint),
                  trailingIcon: check(_biometricEnabled),
                  onPressed: _toggleBiometric,
                  child: Text(l10n.biometricSettingTitle), // 'Sblocco con biometria'
                ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.privacy_tip_outlined),
                onPressed: () => AppInfo.openPrivacy(context),
                child: Text(l10n.memberAccountMessageCustom3), // 'Informativa privacy'
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.info_outline),
                onPressed: () => AppInfo.showAbout(context),
                child: Text(l10n.memberAccountMessageCustom4), // 'Informazioni'
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.help_outline),
                onPressed: () => HelpGuides.open(context, HelpGuides.desktop),
                child: Text(l10n.helpGuideTooltip), // 'Guida'
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.logout),
                onPressed: _logout,
                child: Text(l10n.memberMessageCustom3), // 'Esci'
              ),
              const Divider(height: 1),
              SubmenuButton(
                leadingIcon: const Icon(Icons.translate),
                menuChildren: [
                  MenuItemButton(
                    trailingIcon: check(localeOverride == null),
                    onPressed: () => LocaleOverrideController.set(null),
                    child: Text(l10n.administrationMessaggeCustom24), // 'Automatica'
                  ),
                  for (final locale in AppLocalizations.supportedLocales)
                    MenuItemButton(
                      trailingIcon: check(
                        localeOverride?.languageCode == locale.languageCode,
                      ),
                      onPressed: () => LocaleOverrideController.set(locale),
                      child: Text(locale.languageCode.toUpperCase()),
                    ),
                ],
                child: Text(l10n.administrationMessaggeCustom21), // 'Forza lingua'
              ),
              MenuItemButton(
                leadingIcon: Icon(Icons.restart_alt, color: danger),
                onPressed: _confirmAndResetConfig,
                child: Text(
                  l10n.administrationMessaggeCustom14, // 'Reset configurazione cliente'
                  style: TextStyle(color: danger),
                ),
              ),
            ],
            builder: (context, controller, _) => IconButton(
              tooltip: l10n.memberAccountMessageCustom1, // 'Account'
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () =>
                  controller.isOpen ? controller.close() : controller.open(),
            ),
          );
        },
      ),
    );
  }

  void _showProfilePhotoMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;
    final l10n = AppLocalizations.of(context)!;

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDesktop = responsive.isDesktop;
    final isMobile = responsive.isMobile;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,

      // ───────────────── DRAWER MOBILE ─────────────────
      drawer: isMobile
          ? Drawer(
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                child: Column(
                  children: [
                    const _DrawerHeader(),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: buildMenuTiles(context),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,

      body: Row(
        children: [
          // ───────────────── SIDEBAR ─────────────────
          if (!isMobile)
            Container(
              width: isDesktop ? 280 : 230,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const _SidebarHeader(),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: buildMenuTiles(context),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _profileAvatar(context),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  shellUser.nomeCompleto,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (shellUser.ruolo.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    shellUser.ruolo,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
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

          // ───────────────── MAIN ─────────────────
          Expanded(
            child: Column(
              children: [
                // ───── TOP BAR ─────
                Container(
                  height: 72,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (isMobile)
                        Builder(
                          builder: (context) => IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            icon: const Icon(Icons.menu),
                          ),
                        ),

                      if (isMobile) const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BrandText(
                              currentPageTitle(),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const BrandText(
                              'Boulder Competition Management',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Banner "Ambiente di test" (solo se clienti.fl_test)
                      TestEnvironmentBadge(compact: isMobile),
                      const SizedBox(width: 12),

                      if (!isMobile) ...[
                        const GlobalSearchBar(width: 300),
                        const SizedBox(width: 12),
                      ],

                      const AdminAlertsBell(),
                      _accountMenu(context),
                    ],
                  ),
                ),

                // ───── CONTENT ─────
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: responsive.contentWidth,
                      ),
                      child: Padding(
                        padding: responsive.pagePadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppBreadcrumb(current: currentPageTitle()),
                            const SizedBox(height: 24),
                            Expanded(child: widget.child),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ───── MOBILE NAV ─────
                if (isMobile)
                  NavigationBar(
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    indicatorColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    selectedIndex: currentBottomIndex(),
                    onDestinationSelected: (index) {
                      context.go(mobileRoutes[index]);
                    },
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(Icons.dashboard),
                        label: l10n.shellNavDashboard, // 'Dashboard'
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.emoji_events),
                        label: l10n.shellNavCompetitions, // 'Gare'
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.leaderboard),
                        label: l10n.shellNavRankings, // 'Classifiche'
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.qr_code_scanner),
                        label: l10n.shellNavCheckin, // 'Check-in'
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── MENU ─────────────────

  List<Widget> buildMenuTiles(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return menus.map((menu) {
      final selected = GoRouterState.of(context).uri.path == menu.route;

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Material(
          color: selected ? colorScheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            leading: buildMenuIcon(menu.icon),
            title: Text(menu.label),
            selected: selected,
            selectedColor: colorScheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onTap: () => _handleMenuTap(context, menu.route),
          ),
        ),
      );
    }).toList();
  }

  Future<void> _handleMenuTap(BuildContext context, String route) async {
    if (route == '/login') {
      await _biometric.disable();
      await Supabase.instance.client.auth.signOut();
    }
    if (context.mounted) context.go(route);
  }

  Widget buildMenuIcon(String? iconName) {
    return Icon(kMenuIcons[iconName] ?? Icons.circle);
  }

  String currentPageTitle() {
    final route = GoRouter.of(context).routeInformationProvider.value.uri.path;

    final menu = menus.where((m) => m.route == route);
    if (menu.isEmpty) return 'Boulder Competition';
    return menu.first.label;
  }

  final mobileRoutes = [
    '/dashboard',
    '/competitions',
    '/rankings',
    '/check-in',
  ];

  int currentBottomIndex() {
    final current = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;

    final index = mobileRoutes.indexOf(current);
    return index < 0 ? 0 : index;
  }
}

// ───────────────── UI ─────────────────

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrandText(
            'Boulder Admin',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            'Competition Platform',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Text(
        'MENU',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class AppBreadcrumb extends StatelessWidget {
  final String current;

  const AppBreadcrumb({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Home',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        ),
        Flexible(
          child: Text(
            current,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }
}
