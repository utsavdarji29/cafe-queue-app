import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _currentObscure = true;
  bool _newObscure     = true;
  bool _confirmObscure = true;
  bool _saving         = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).changePassword(
            currentPassword: _currentCtrl.text,
            newPassword:     _newCtrl.text,
            passwordConfirm: _confirmCtrl.text,
          );
      if (!mounted) return;
      AppSnackBar.success(context, 'Password changed successfully.');
      Navigator.pop(context);
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg  = (data is Map)
          ? (data['error'] ?? data['message'] ?? 'Failed to change password.').toString()
          : 'Failed to change password.';
      AppSnackBar.error(context, msg);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(children: [
                _fieldTile(
                  label:     'CURRENT PASSWORD',
                  ctrl:      _currentCtrl,
                  obscure:   _currentObscure,
                  onToggle:  () => setState(() => _currentObscure = !_currentObscure),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your current password' : null,
                ),
                const Divider(height: 1),
                _fieldTile(
                  label:    'NEW PASSWORD',
                  ctrl:     _newCtrl,
                  obscure:  _newObscure,
                  onToggle: () => setState(() => _newObscure = !_newObscure),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'At least 6 characters' : null,
                ),
                const Divider(height: 1),
                _fieldTile(
                  label:    'CONFIRM PASSWORD',
                  ctrl:     _confirmCtrl,
                  obscure:  _confirmObscure,
                  onToggle: () => setState(() => _confirmObscure = !_confirmObscure),
                  validator: (v) =>
                      v != _newCtrl.text ? 'Passwords do not match' : null,
                  last: true,
                ),
              ]),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: const Text('Save Password'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldTile({
    required String label,
    required TextEditingController ctrl,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
    bool last = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: AppTheme.brownDark)),
          const SizedBox(height: 8),
          TextFormField(
            controller:  ctrl,
            obscureText: obscure,
            validator:   validator,
            style: const TextStyle(fontSize: 14, color: AppTheme.brownDark),
            decoration: InputDecoration(
              filled:     true,
              fillColor:  Colors.white,
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.brown, size: 18),
              suffixIcon: IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppTheme.brown.withValues(alpha: 0.5),
                  size: 18,
                ),
                onPressed: onToggle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
