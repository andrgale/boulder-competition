import 'package:flutter/material.dart';
import 'package:boulder_competition/shared/widgets/brand_text.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boulder_competition/l10n/app_localizations.dart';
import '../../../core/services/auth_service.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';
import 'package:boulder_competition/shared/widgets/biometric_offer_dialog.dart';

class AthleteLoginPage extends StatefulWidget {
  /// Email pre-valorizzata (es. dopo registrazione o cambio password)
  final String? initialEmail;

  const AthleteLoginPage({super.key, this.initialEmail});

  @override
  State<AthleteLoginPage> createState() => _AthleteLoginPageState();
}

class _AthleteLoginPageState extends State<AthleteLoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final authService = AuthService();
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  bool loading = false;
  bool resetting = false;
  bool obscurePassword = true;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) {
      emailController.text = widget.initialEmail!;
    }
  }

  Future<void> login() async {
    try {
      setState(() {
        loading = true;
      });

      final email = emailController.text.trim();
      final password = passwordController.text.trim();

      await authService.signIn(email: email, password: password);

      final user = Supabase.instance.client.auth.currentUser!;

      final profile = await Supabase.instance.client
          .from('profiles')
          .select('password_changed')
          .eq('auth_user_id', user.id)
          .single();

      if (!mounted) return;

      if (profile['password_changed'] == false) {
        context.go(
          '/athlete-change-password',
          extra: {'email': email, 'password': password},
        );
      } else {
        // Una sola volta: proposta di sblocco con biometria
        await offerBiometricUnlock(context);
        if (!mounted) return;
        context.go('/athlete-home');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.athleteMessageCustom34(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// Password dimenticata: popup di conferma (con l'email, precompilata da
  /// quella del login); la Edge Function reset-athlete-password imposta una
  /// password provvisoria, la salva in profiles.psw_first_time con
  /// password_changed = false e manda la mail RESET_PASSWORD. Al login con la
  /// password provvisoria viene chiesto di cambiarla (/athlete-change-password).
  Future<void> forgotPassword() async {
    final dialogEmailController = TextEditingController(
      text: emailController.text.trim(),
    );
    final formKey = GlobalKey<FormState>();

    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.memberForgotPasswordTitle),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.memberForgotPasswordMessage),
              const SizedBox(height: 16),
              TextFormField(
                controller: dialogEmailController,
                keyboardType: TextInputType.emailAddress,
                autofocus: dialogEmailController.text.isEmpty,
                decoration: InputDecoration(
                  labelText: l10n.athleteMessageCustom29, // 'Email'
                  prefixIcon: const Icon(Icons.email),
                ),
                validator: (value) =>
                    _emailPattern.hasMatch(value?.trim() ?? '')
                    ? null
                    : l10n.memberForgotPasswordInvalidEmail,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(
                  dialogContext,
                  dialogEmailController.text.trim().toLowerCase(),
                );
              }
            },
            child: Text(l10n.memberForgotPasswordConfirm),
          ),
        ],
      ),
    );
    dialogEmailController.dispose();
    if (email == null || !mounted) return;

    setState(() => resetting = true);
    try {
      await Supabase.instance.client.functions.invoke(
        'reset-athlete-password',
        body: {
          'email': email,
          'language': Localizations.localeOf(context).languageCode,
        },
      );
      if (!mounted) return;
      // si resta sul login con l'email pronta per la password provvisoria
      emailController.text = email;
      passwordController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.memberForgotPasswordSent),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      debugPrint('reset-athlete-password: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.memberForgotPasswordError)),
      );
    } finally {
      if (mounted) setState(() => resetting = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground(const Color(0xFFF6F8FB)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.terrain,
                        size: 72,
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 16),
                      BrandText(
                        l10n.athleteMessageCustom27,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.athleteMessageCustom28,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 32),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: l10n.athleteMessageCustom29, // 'Email'
                          prefixIcon: const Icon(Icons.email),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          labelText: l10n.athleteMessageCustom30, // 'Password'
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: loading ? null : login,
                          child: loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.athleteMessageCustom31),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          onPressed: loading || resetting
                              ? null
                              : forgotPassword,
                          child: resetting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.memberForgotPasswordButton),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          context.go(
                            '/athlete-change-password',
                            extra: {
                              'email': emailController.text.trim(),
                              'password': passwordController.text,
                            },
                          );
                        },
                        child: Text(l10n.athleteMessageCustom32),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () {
                          context.go('/athlete-registration');
                        },
                        child: Text(l10n.athleteMessageCustom33),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
