import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';
import '../../widgets/google_sign_in_button.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () async {
      final restoredRoute = await AppState.instance.tryRestoreSession();
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.pushReplacementNamed(
          context,
          restoredRoute ?? '/onboarding',
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset(
                'assets/images/fis7etk_logo.png',
                width: 92,
                height: 92,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.favorite_rounded,
                  size: 78,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'FiS7etk',
              style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Healthier every day',
              style: TextStyle(color: Color(0xFFE6F1EE), fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int page = 0;
  final pages = const [
    (
      'Track your health',
      'Keep all your daily readings and progress in one place.',
      Icons.monitor_heart_rounded,
    ),
    (
      'Stay on track',
      'Set routines and build healthier habits with gentle reminders.',
      Icons.notifications_active_rounded,
    ),
    (
      'Better care',
      'Share updates and stay connected with your healthcare journey.',
      Icons.volunteer_activism_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/login'),
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: pages.length,
                onPageChanged: (v) => setState(() => page = v),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(110),
                        ),
                        child: Icon(
                          pages[i].$3,
                          size: 110,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 36),
                      Text(
                        pages[i].$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        pages[i].$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: page == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: page == i
                        ? AppColors.primary
                        : const Color(0xFFCEDAD7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: ElevatedButton(
                onPressed: () {
                  if (page < pages.length - 1) {
                    controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  } else {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                },
                child: Text(page == pages.length - 1 ? 'Get Started' : 'Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;
  bool loading = false;
  bool _dialogOpen = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to continue',
                  style: TextStyle(color: AppColors.muted, fontSize: 16),
                ),
                const SizedBox(height: 36),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) => v == null || !v.contains('@')
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: password,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => obscure = !obscure),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 8
                      ? 'Password must be at least 8 characters'
                      : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showForgotPasswordDialog(context),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => loading = true);
                          try {
                            final nextRoute =
                                await AppState.instance.loginWithEmail(
                              emailInput: email.text,
                              password: password.text,
                            );
                            if (!context.mounted) return;
                            if (nextRoute == null) {
                              final targetEmail = email.text.trim();
                              final currentPass = password.text;
                              await Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => EmailOtpScreen(
                                    targetEmail: targetEmail,
                                    description:
                                        'Enter the 6-digit login code sent to $targetEmail',
                                    onResend: () =>
                                        AppState.instance.authApi.login(
                                      email: targetEmail,
                                      password: currentPass,
                                    ),
                                    onVerify: (code) =>
                                        AppState.instance.verifyLoginOtp(
                                      emailInput: targetEmail,
                                      code: code,
                                    ),
                                  ),
                                ),
                              );
                            } else {
                              Navigator.pushReplacementNamed(context, nextRoute);
                            }
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) {
                              setState(() => loading = false);
                            }
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Login'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'or',
                        style: TextStyle(
                          color: AppColors.muted.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                GoogleSignInButton(
                  disabled: loading,
                  hidden: _dialogOpen,
                  onLoadingChanged: (v) {
                    if (mounted) setState(() => loading = v);
                  },
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/register'),
                      child: const Text('Sign Up'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.mint.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD2E5DF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quick Demo Access (Test Roles)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _demoRoleBtn(
                              context,
                              'Patient',
                              '/home',
                              'Patient',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _demoRoleBtn(
                              context,
                              'Caregiver',
                              '/caregiver-home',
                              'Caregiver',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _demoRoleBtn(
                              context,
                              'Doctor',
                              '/doctor-home',
                              'Doctor',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _demoRoleBtn(
    BuildContext context,
    String label,
    String route,
    String roleName,
  ) => OutlinedButton(
    onPressed: () async {
      await AppState.instance.enterDemoMode(roleName);
      AppState.instance.profileSetupComplete = true;
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, route);
    },
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 10),
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.primary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
  );

  Future<void> _showForgotPasswordDialog(BuildContext context) async {
    final emailCtrl = TextEditingController(text: email.text);
    final codeCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    var stepReset = false;
    var submitting = false;

    setState(() => _dialogOpen = true);
    try {
      await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(stepReset ? 'Enter Reset Code' : 'Forgot Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                enabled: !stepReset,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Account email'),
              ),
              if (stepReset) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '6-digit reset code',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password (min 8 chars)',
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setDialogState(() => submitting = true);
                      try {
                        if (!stepReset) {
                          await AppState.instance.authApi.forgotPassword(
                            email: emailCtrl.text,
                          );
                          setDialogState(() => stepReset = true);
                        } else {
                          await AppState.instance.authApi.resetPassword(
                            email: emailCtrl.text,
                            code: codeCtrl.text,
                            newPassword: newPassCtrl.text,
                          );
                          if (!dialogCtx.mounted || !context.mounted) return;
                          Navigator.pop(dialogCtx);
                          showSuccessSnackBar(
                            context,
                            'Password updated. Please login.',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          showErrorSnackBar(context, e);
                        }
                      } finally {
                        if (ctx.mounted) {
                          setDialogState(() => submitting = false);
                        }
                      }
                    },
              child: Text(stepReset ? 'Reset Password' : 'Send Code'),
            ),
          ],
        ),
      ),
    );
    } finally {
      if (mounted) setState(() => _dialogOpen = false);
      emailCtrl.dispose();
      codeCtrl.dispose();
      newPassCtrl.dispose();
    }
  }
}

/// Dedicated OTP verification page (replaces dialog overlay to prevent web iframe click-through).
class EmailOtpScreen extends StatefulWidget {
  const EmailOtpScreen({
    super.key,
    required this.targetEmail,
    required this.description,
    required this.onResend,
    required this.onVerify,
  });

  final String targetEmail;
  final String description;
  final Future<void> Function() onResend;
  final Future<String> Function(String code) onVerify;

  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  final _codeCtrl = TextEditingController();
  bool _submitting = false;
  bool _resending = false;
  String? _errorText;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || _resending) return;
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _errorText = 'Enter the 6-digit verification code.');
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final route = await widget.onVerify(code);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
    } catch (e) {
      if (mounted) {
        setState(() => _errorText = formatApiError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _resend() async {
    if (_submitting || _resending) return;
    setState(() {
      _resending = true;
      _errorText = null;
    });
    try {
      await widget.onResend();
      if (!mounted) return;
      showSuccessSnackBar(
        context,
        'A new verification code was sent to ${widget.targetEmail}',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _errorText = formatApiError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Email Verification')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.mark_email_read_outlined,
                  size: 32,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Verify your email',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.description,
                style: const TextStyle(color: AppColors.muted, fontSize: 15),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: '6-digit OTP code',
                  hintText: '000000',
                  prefixIcon: Icon(Icons.pin_outlined),
                  counterText: '',
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  style: const TextStyle(color: AppColors.red, fontSize: 13),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submitting || _resending ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Verify'),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _submitting || _resending ? null : _resend,
                  child: Text(
                    _resending ? 'Sending...' : 'Resend Code',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool obscure = true;
  bool obscureConfirm = true;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  double get _strength {
    final p = password.text;
    if (p.isEmpty) return 0;
    double score = 0;
    if (p.length >= 6) score += 0.35;
    if (p.length >= 8) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(p) || RegExp(r'[0-9]').hasMatch(p)) score += 0.25;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score += 0.15;
    return score.clamp(0.15, 1.0);
  }

  String get _strengthLabel {
    final p = password.text;
    if (p.isEmpty) return '';
    if (_strength < 0.4) return 'Weak password';
    if (_strength < 0.7) return 'Good password strength';
    return 'Strong password';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create your account',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Take the first step towards a healthier you',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Full name must be at least 2 characters'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Enter your email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) => v == null || !v.contains('@')
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: password,
                  obscureText: obscure,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Create a password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => obscure = !obscure),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 8
                      ? 'Password must be at least 8 characters'
                      : null,
                ),
                if (password.text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _strength,
                      minHeight: 5,
                      color: _strength < 0.4 ? AppColors.red : AppColors.primary,
                      backgroundColor: const Color(0xFFE0EAE7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _strengthLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _strength < 0.4 ? AppColors.red : AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: confirmPassword,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm password',
                    hintText: 'Confirm your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (v != password.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => loading = true);
                          try {
                            final nextRoute =
                                await AppState.instance.registerWithEmail(
                              fullName: name.text,
                              emailInput: email.text,
                              password: password.text,
                            );
                            if (!context.mounted) return;
                            if (nextRoute == null) {
                              final targetEmail = email.text.trim();
                              final fullName = name.text.trim();
                              final currentPass = password.text;
                              await Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => EmailOtpScreen(
                                    targetEmail: targetEmail,
                                    description:
                                        'Enter the 6-digit verification code sent to $targetEmail',
                                    onResend: () =>
                                        AppState.instance.authApi.register(
                                      fullName: fullName,
                                      email: targetEmail,
                                      password: currentPass,
                                    ),
                                    onVerify: (code) =>
                                        AppState.instance.verifyRegisterOtp(
                                      emailInput: targetEmail,
                                      code: code,
                                    ),
                                  ),
                                ),
                              );
                            } else {
                              Navigator.pushReplacementNamed(context, nextRoute);
                            }
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) {
                              setState(() => loading = false);
                            }
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Create account'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                GoogleSignInButton(
                  disabled: loading,
                  onLoadingChanged: (v) {
                    if (mounted) setState(() => loading = v);
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Already have an account? '),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, '/login'),
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});
  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String role = 'Patient';
  bool loading = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose role')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How will you use FiS7etk?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select the option that describes you',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: ListView(
                  children: ['Patient', 'Caregiver', 'Doctor'].map((r) {
                    final icon = r == 'Patient'
                        ? Icons.person_rounded
                        : r == 'Caregiver'
                        ? Icons.family_restroom_rounded
                        : Icons.medical_services_rounded;
                    final selected = role == r;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: InkWell(
                        onTap: () => setState(() => role = r),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.mint : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : const Color(0xFFE1E8E6),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.pale,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  icon,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  r,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        setState(() => loading = true);
                        try {
                          await AppState.instance.selectRoleApi(role);
                          if (!context.mounted) return;
                          Navigator.pushNamed(
                            context,
                            role == 'Patient'
                                ? '/profile'
                                : role == 'Caregiver'
                                ? '/caregiver-profile'
                                : '/doctor-profile',
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          showErrorSnackBar(context, e);
                        } finally {
                          if (mounted) {
                            setState(() => loading = false);
                          }
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
