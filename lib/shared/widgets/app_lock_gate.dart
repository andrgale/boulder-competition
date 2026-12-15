import 'dart:async';

import 'package:boulder_competition/core/services/app_lock_controller.dart';
import 'package:boulder_competition/core/services/biometric_service.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Va messo nel `builder` di MaterialApp.router, sopra tutte le pagine.
///
/// - registra l'attività dell'utente (tocchi e scroll) per [AppLockController];
/// - mostra l'avviso poco prima del blocco;
/// - quando l'app è bloccata nasconde le pagine (senza smontarle: chi stava
///   compilando un form ritrova tutto dopo lo sblocco) e mostra la
///   schermata di sblocco.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child, required this.onLogout});

  final Widget child;

  /// "Esci dall'account" dalla schermata di blocco.
  final Future<void> Function() onLogout;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _controller = AppLockController.instance;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _warning;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLockChanged);
    _controller.onWarning = _showWarning;
    _controller.onWarningCancelled = _hideWarning;
  }

  @override
  void dispose() {
    _controller.removeListener(_onLockChanged);
    if (_controller.onWarning == _showWarning) _controller.onWarning = null;
    if (_controller.onWarningCancelled == _hideWarning) {
      _controller.onWarningCancelled = null;
    }
    super.dispose();
  }

  void _onLockChanged() {
    if (!mounted) return;
    if (_controller.isLocked) {
      // chiude la tastiera della pagina sottostante
      FocusManager.instance.primaryFocus?.unfocus();
      _hideWarning();
    }
    setState(() {});
  }

  void _showWarning() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    if (messenger == null || l10n == null) return;
    final warning = messenger.showSnackBar(
      SnackBar(
        content: Text(
          l10n.appLockWarning(AppLockController.warningBefore.inSeconds),
        ),
        duration: AppLockController.warningBefore,
      ),
    );
    _warning = warning;
    warning.closed.then((_) {
      if (identical(_warning, warning)) _warning = null;
    });
  }

  void _hideWarning() {
    if (_warning == null || !mounted) return;
    _warning = null;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  @override
  Widget build(BuildContext context) {
    final locked = _controller.isLocked;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _controller.registerActivity(),
      onPointerSignal: (_) => _controller.registerActivity(),
      // desktop: anche il solo movimento del mouse conta come attività
      onPointerHover: (_) => _controller.registerActivity(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(offstage: locked, child: widget.child),
          if (locked)
            // Overlay proprio: i campi di testo ne hanno bisogno e qui
            // siamo sopra il Navigator dell'app.
            Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => _LockScreen(onLogout: widget.onLogout),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen({required this.onLogout});

  final Future<void> Function() onLogout;

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  final _passwordController = TextEditingController();
  final _biometric = BiometricService.instance;

  bool _biometricEnabled = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  String? get _email => Supabase.instance.client.auth.currentUser?.email;

  @override
  void initState() {
    super.initState();
    unawaited(_initBiometric());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _initBiometric() async {
    final enabled = await _biometric.isEnabledForCurrentUser();
    if (!mounted) return;
    setState(() => _biometricEnabled = enabled);
    if (enabled) {
      // piccola attesa: al ritorno dal background iOS può annullare una
      // richiesta Face ID partita durante la transizione
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) await _unlockWithBiometric();
    }
  }

  Future<void> _unlockWithBiometric() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await _biometric.authenticate(l10n.appLockBiometricReason);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) AppLockController.instance.unlock();
  }

  Future<void> _unlockWithPassword() async {
    final email = _email;
    final password = _passwordController.text;
    if (_busy || email == null || password.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      AppLockController.instance.unlock();
    } on AuthException catch (error) {
      debugPrint('Sblocco con password non riuscito: ${error.message}');
      if (!mounted) return;
      setState(() => _error = l10n.appLockWrongPassword);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onLogout();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.appLockTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.appLockMessage(
                      AppLockController.instance.timeout.inMinutes,
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (_email != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _email!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  if (_biometricEnabled) ...[
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _unlockWithBiometric,
                        icon: const Icon(Icons.fingerprint),
                        label: Text(l10n.appLockUnlockBiometric),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.appLockOrPassword,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    enabled: !_busy,
                    onSubmitted: (_) => _unlockWithPassword(),
                    decoration: InputDecoration(
                      labelText: l10n.appLockPasswordLabel,
                      prefixIcon: const Icon(Icons.lock),
                      errorText: _error,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 50,
                    child: _biometricEnabled
                        ? OutlinedButton(
                            onPressed: _busy ? null : _unlockWithPassword,
                            child: Text(l10n.appLockUnlock),
                          )
                        : FilledButton(
                            onPressed: _busy ? null : _unlockWithPassword,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.appLockUnlock),
                          ),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _busy ? null : _logout,
                    icon: const Icon(Icons.logout),
                    label: Text(l10n.appLockLogout),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
