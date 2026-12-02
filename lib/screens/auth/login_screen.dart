import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../widgets/shared.dart';

class LoginScreen extends ConsumerStatefulWidget {
  /// 0 = Sign In tab, 1 = Create Account tab
  final int initialTab;
  const LoginScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late int _tab;

  // Sign-in form
  final _loginKey = GlobalKey<FormState>();
  final _loginPhone = TextEditingController();
  final _loginPass = TextEditingController();
  bool _loginObscure = true;
  bool _loginLoading = false;

  // Register form
  final _regKey = GlobalKey<FormState>();
  final _regCafe = TextEditingController();
  final _regName = TextEditingController();
  final _regPhone = TextEditingController();
  final _regEmail = TextEditingController();
  final _regPass = TextEditingController();
  final _regConfirm = TextEditingController();
  bool _regObscure = true;
  bool _regConfirmObscure = true;
  bool _regLoading = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _loginPhone.dispose();
    _loginPass.dispose();
    _regCafe.dispose();
    _regName.dispose();
    _regPhone.dispose();
    _regEmail.dispose();
    _regPass.dispose();
    _regConfirm.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _signIn() async {
    if (!_loginKey.currentState!.validate()) return;
    setState(() => _loginLoading = true);
    try {
      await ref
          .read(authProvider.notifier)
          .login(phone: _loginPhone.text.trim(), password: _loginPass.text);
    } on DioException catch (e) {
      if (!mounted) return;
      String msg = 'Login failed. Check your credentials.';
      final data = e.response?.data;
      if (data is Map) {
        msg = (data['error'] ?? data['message'] ?? msg).toString();
      }
      _showError(msg);
    } finally {
      if (mounted) setState(() => _loginLoading = false);
    }
  }

  Future<void> _register() async {
    if (!_regKey.currentState!.validate()) return;
    setState(() => _regLoading = true);
    try {
      await ref
          .read(authProvider.notifier)
          .register(
            cafeName: _regCafe.text.trim(),
            managerName: _regName.text.trim(),
            phone: _regPhone.text.trim(),
            email: _regEmail.text.trim(),
            password: _regPass.text,
            passwordConfirm: _regConfirm.text,
          );
    } on DioException catch (e) {
      if (!mounted) return;
      String msg = 'Registration failed.';
      final data = e.response?.data;
      if (data is Map) {
        if (data['errors'] is Map) {
          msg = (data['errors'] as Map).values.first.toString();
        } else {
          msg = (data['error'] ?? data['message'] ?? msg).toString();
        }
      }
      _showError(msg);
    } catch (_) {
      if (!mounted) return;
      _showError('An unexpected error occurred. Please try again.');
    } finally {
      if (mounted) setState(() => _regLoading = false);
    }
  }

  void _showError(String msg) => AppSnackBar.error(context, msg);

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFCF8),
              AppTheme.cream,
              Color(0xFFF4E7D8),
            ],
            stops: [0.0, 0.58, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height
                    - MediaQuery.paddingOf(context).top
                    - MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                const SizedBox(height: 40),

                const AuthBrandHeader(),

                const SizedBox(height: 24),

                // ── Tab switcher ─────────────────────────────
                _TabSwitcher(
                  selectedIndex: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),

                const SizedBox(height: 30),

                // ── Form ─────────────────────────────────────
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: _tab == 0
                      ? _buildSignInForm(key: const ValueKey('signin'))
                      : _buildRegisterForm(key: const ValueKey('register')),
                ),

                const SizedBox(height: 36),
                const Center(child: AppVersionFooter()),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  // ── Sub-forms ──────────────────────────────────────────────────────────────

  Widget _buildSignInForm({Key? key}) {
    return Form(
      key: _loginKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome Back',
            style: AppTheme.serif(
              31,
              weight: FontWeight.w700,
              color: AppTheme.brownDark,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to access your coffee shop queue console',
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: AppTheme.brown.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 28),
          _buildField(
            label: 'PHONE NUMBER',
            ctrl: _loginPhone,
            icon: Icons.phone_outlined,
            hint: '+91 98765 43210',
            keyboard: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d\+\s\-]'))],
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your phone number' : null,
          ),
          const SizedBox(height: 16),
          // PASSWORD label + forgot link on same row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'PASSWORD',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: AppTheme.brownDark),
              ),
              GestureDetector(
                onTap: () => context.go('/forgot-password'),
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.brown.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller:  _loginPass,
            obscureText: _loginObscure,
            validator:   (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
            style: const TextStyle(fontSize: 14, color: AppTheme.brownDark),
            decoration: InputDecoration(
              hintText:   'Min 5 characters',
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.brown, size: 18),
              filled:     true,
              fillColor:  Colors.white.withValues(alpha: 0.92),
              suffixIcon: IconButton(
                icon: Icon(
                  _loginObscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppTheme.brown.withValues(alpha: 0.5),
                  size: 18,
                ),
                onPressed: () => setState(() => _loginObscure = !_loginObscure),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _buildCtaButton(
            label: 'Sign In as Barista',
            loading: _loginLoading,
            onTap: _signIn,
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm({Key? key}) {
    return Form(
      key: _regKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join Cafe Queue',
            style: AppTheme.serif(
              31,
              weight: FontWeight.w700,
              color: AppTheme.brownDark,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Set up your contactless queuing digital storefront.',
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: AppTheme.brown.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 28),
          _buildField(
            label: 'CAFE NAME',
            ctrl: _regCafe,
            icon: Icons.coffee_outlined,
            hint: 'e.g. The Brew Lab',
            capitalize: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Cafe name is required'
                : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'YOUR NAME',
            ctrl: _regName,
            icon: Icons.person_outline_rounded,
            hint: 'Manager / Owner name',
            capitalize: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Your name is required'
                : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'PHONE NUMBER',
            ctrl: _regPhone,
            icon: Icons.phone_outlined,
            hint: '+91 98765 43210',
            keyboard: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d\+\s\-]'))],
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Phone number is required';
              if (v.trim().length < 7) return 'Enter a valid phone number';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'EMAIL ADDRESS',
            ctrl: _regEmail,
            icon: Icons.mail_outline_rounded,
            hint: 'barista@yourcafe.com',
            keyboard: TextInputType.emailAddress,
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'PASSWORD',
            ctrl: _regPass,
            icon: Icons.lock_outline_rounded,
            hint: 'Min 6 characters',
            obscure: _regObscure,
            onToggleObscure: () => setState(() => _regObscure = !_regObscure),
            validator: (v) =>
                (v == null || v.length < 6) ? 'At least 6 characters' : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'CONFIRM PASSWORD',
            ctrl: _regConfirm,
            icon: Icons.lock_outline_rounded,
            hint: 'Repeat password',
            obscure: _regConfirmObscure,
            onToggleObscure: () => setState(() => _regConfirmObscure = !_regConfirmObscure),
            validator: (v) =>
                v != _regPass.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 28),
          _buildCtaButton(
            label: 'Launch Digital Queue',
            loading: _regLoading,
            onTap: _register,
          ),
        ],
      ),
    );
  }

  // ── Reusable field widget ──────────────────────────────────────────────────

  Widget _buildField({
    required String label,
    required TextEditingController ctrl,
    required IconData icon,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    TextCapitalization capitalize = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    bool? obscure,
    VoidCallback? onToggleObscure,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.brownDark,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboard,
          textCapitalization: capitalize,
          inputFormatters: inputFormatters,
          obscureText: obscure ?? false,
          validator: validator,
          style: const TextStyle(fontSize: 14, color: AppTheme.brownDark),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.brown, size: 18),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.92),
            suffixIcon: onToggleObscure != null
                ? IconButton(
                    icon: Icon(
                      obscure!
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppTheme.brown.withValues(alpha: 0.5),
                      size: 18,
                    ),
                    onPressed: onToggleObscure,
                  )
                : null,
          ),
        ),
      ],
    );
  }

  // ── CTA button ─────────────────────────────────────────────────────────────

  Widget _buildCtaButton({
    required String label,
    required bool loading,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label),
                  const SizedBox(width: 8),
                  const Text('→', style: TextStyle(fontSize: 17)),
                ],
              ),
      ),
    );
  }
}

// ─── Tab Switcher ─────────────────────────────────────────────────────────────

class _TabSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  const _TabSwitcher({required this.selectedIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAD9C4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(children: [_tab('Sign In', 0), _tab('Create Account', 1)]),
    );
  }

  Widget _tab(String label, int index) {
    final isSelected = selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.brownDark : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.brownDark.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? Colors.white
                  : AppTheme.brownDark.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
