import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../core/app_config/app_config_controller.dart';
import '../../portal/presentation/portal_controller.dart';
import '../../portal/presentation/portal_shell.dart';
import '../data/biometric_login_service.dart';
import '../data/account_session_store.dart';
import 'auth_controller.dart';
import 'widgets/error_banner.dart';
import 'widgets/gradient_button.dart';

/// Compact, app-native sign-in screen that keeps the existing secure
/// authentication, biometric, and saved-account flows intact.
class LoginScreen extends StatefulWidget {
  final AuthController authController;
  final PortalController portalController;
  final AppConfigController appConfigController;
  final ThemeModeController themeModeController;
  final BiometricLoginService biometricLoginService;
  final bool biometricUnlockAvailable;

  const LoginScreen({
    super.key,
    required this.authController,
    required this.portalController,
    required this.appConfigController,
    required this.themeModeController,
    required this.biometricLoginService,
    this.biometricUnlockAvailable = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _whatsappSupportUrl = 'https://wa.me/218923339798';

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  late Future<List<SavedAccount>> _savedAccounts;

  @override
  void initState() {
    super.initState();
    _savedAccounts = widget.authController.repository.savedAccounts();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus(); // Dismiss keyboard

    final success = await widget.authController.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (success && mounted) {
      setState(() {
        _savedAccounts = widget.authController.repository.savedAccounts();
      });
      _openPortal();
    }
  }

  Future<void> _openSavedAccount(SavedAccount account) async {
    final opened = await widget.authController.repository.switchAccount(
      account.id,
    );
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر فتح الحساب المحفوظ. سجّل الدخول به مرة أخرى.'),
        ),
      );
      return;
    }
    _openPortal();
  }

  Future<void> _handleBiometricLogin() async {
    try {
      if (!await widget.biometricLoginService.unlock()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('لم يتم التحقق من البصمة. حاول مرة أخرى.'),
            ),
          );
        }
        return;
      }
      if (mounted) _openPortal();
    } on BiometricLoginException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  void _openPortal() {
    // Configuration is an optional experience enhancement. It must never
    // delay a successful login or trap the customer on the loading state.
    unawaited(widget.appConfigController.refresh());
    // The root-owned controller survives a MaterialApp rebuild (for example
    // when a local theme preference changes). Reset it before a new sign-in
    // so no previous account state can survive the transition, then start the
    // first authenticated request before the route is painted.
    widget.portalController.resetForAccountSwitch();
    unawaited(widget.portalController.loadAll(force: true));
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PortalShell(
          controller: widget.portalController,
          authController: widget.authController,
          appConfigController: widget.appConfigController,
          themeModeController: widget.themeModeController,
          biometricLoginService: widget.biometricLoginService,
        ),
      ),
    );
  }

  Future<void> _openSupport() async {
    final uri = Uri.parse(_whatsappSupportUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _NightModeButton(
                        controller: widget.themeModeController,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _LoginBrand(),
                    const SizedBox(height: 32),
                    Text(
                      'مرحباً بعودتك',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'سجّل الدخول لإدارة حساب الإنترنت الخاص بك.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 26),
                    _buildFormCard(),
                    const SizedBox(height: 26),
                    _SupportFooter(onTapSupport: _openSupport),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    final colors = Theme.of(context).colorScheme;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
          border: outline,
          enabledBorder: outline,
          focusedBorder: outline.copyWith(
            borderSide: BorderSide(color: colors.primary, width: 1.5),
          ),
          errorBorder: outline.copyWith(
            borderSide: BorderSide(color: colors.error),
          ),
        ),
      ),
      child: Form(
        key: _formKey,
        child: ListenableBuilder(
          listenable: widget.authController,
          builder: (context, _) {
            final controller = widget.authController;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  alignment: Alignment.topCenter,
                  child: controller.errorMessage != null
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ErrorBanner(message: controller.errorMessage!),
                        )
                      : const SizedBox.shrink(),
                ),
                const _FieldLabel('اسم المستخدم'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  decoration: const InputDecoration(
                    hintText: 'مثال: ATK-mohammedmustafa',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'الرجاء إدخال اسم المستخدم'
                      : null,
                ),
                const SizedBox(height: 20),
                const _FieldLabel('كلمة المرور'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _handleLogin(),
                  decoration: InputDecoration(
                    hintText: '••••••••••••',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'الرجاء إدخال كلمة المرور'
                      : null,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Switch.adaptive(
                      value: _rememberMe,
                      onChanged: (value) => setState(() => _rememberMe = value),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'تذكر بيانات الدخول',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GradientButton(
                  label: 'الدخول إلى حسابي',
                  loadingLabel: 'جاري التحقق من البيانات...',
                  isLoading: controller.isLoading,
                  onPressed: _handleLogin,
                ),
                if (widget.biometricUnlockAvailable) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: controller.isLoading
                        ? null
                        : _handleBiometricLogin,
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('تسجيل الدخول بالبصمة'),
                  ),
                ],
                FutureBuilder<List<SavedAccount>>(
                  future: _savedAccounts,
                  builder: (context, snapshot) {
                    final accounts = snapshot.data ?? const <SavedAccount>[];
                    if (accounts.length < 2) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: OutlinedButton.icon(
                        onPressed: controller.isLoading
                            ? null
                            : () => _showSavedAccounts(accounts),
                        icon: const Icon(Icons.switch_account_outlined),
                        label: const Text('التبديل بين الحسابات المسجلة'),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showSavedAccounts(List<SavedAccount> accounts) async {
    final selected = await showModalBottomSheet<SavedAccount>(
      context: context,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر الحساب',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              ...accounts.map(
                (account) => ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(account.username),
                  onTap: () => Navigator.of(context).pop(account),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) await _openSavedAccount(selected);
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 13,
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Image.asset(
          isDark
              ? 'assets/images/brand_logo_white.png'
              : 'assets/images/brand_logo_blue.png',
          height: 132,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              const Icon(Icons.wifi_rounded, color: AppColors.indigo, size: 42),
        ),
      ],
    );
  }
}

class _NightModeButton extends StatelessWidget {
  final ThemeModeController controller;

  const _NightModeButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final dark = controller.mode == ThemeMode.dark;
        return IconButton(
          tooltip: dark ? 'الوضع النهاري' : 'الوضع الليلي',
          onPressed: () => controller.setDark(!dark),
          icon: Icon(
            dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
        );
      },
    );
  }
}

class _SupportFooter extends StatelessWidget {
  final VoidCallback onTapSupport;

  const _SupportFooter({required this.onTapSupport});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'تحتاج مساعدة؟ ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        TextButton(
          onPressed: onTapSupport,
          child: const Text(
            'تواصل مع الدعم الفني',
            style: TextStyle(
              color: AppColors.indigo,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
