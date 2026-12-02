import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _phoneCtrl   = TextEditingController();
  final _nameCtrl    = TextEditingController();
  int  _partySize    = 1;
  bool _loading      = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit({bool force = false}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final api    = ref.read(apiServiceProvider);
      final result = await api.addCustomer(
        phone:          _phoneCtrl.text.trim(),
        partySize:      _partySize,
        customerName:   _nameCtrl.text.trim(),
        forceDuplicate: force,
      );

      if (!mounted) return;

      if (result.containsKey('warning') && result['warning'] == 'duplicate' && !force) {
        _showDuplicateDialog(result);
        return;
      }

      // The queue screen shows the new guest as soon as it is back on screen; no need to wait here.
      unawaited(ref.read(queueProvider.notifier).reload());
      if (!mounted) return;
      AppSnackBar.success(context, 'Customer added to queue');
      context.pop();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data as Map?)?['message'] as String? ?? 'Failed to add customer.';
      AppSnackBar.error(context, msg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showDuplicateDialog(Map<String, dynamic> result) {
    final existing = result['existing_entry'] as Map<String, dynamic>?;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Already in queue'),
        content: Text(
          existing != null
              ? 'This phone number is already in the queue as #${existing['queue_number']} (${existing['status']}). Add again anyway?'
              : 'This phone number is already in the active queue. Add again anyway?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
            onPressed: () {
              Navigator.pop(context);
              _submit(force: true);
            },
            child: const Text('Add anyway'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Customer')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.brown,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brown.withValues(alpha: 0.16),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.person_add_alt_1_outlined, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      'New Queue Guest',
                      style: AppTheme.serif(20, weight: FontWeight.w700, color: Colors.white, height: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add walk-ins quickly with the details staff need most.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ])),
                ]),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEAD9C4)),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brownDark.withValues(alpha: 0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _fieldLabel('Customer name'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    // Same limit as the server (the name column holds 100 characters).
                    maxLength: 100,
                    decoration: const InputDecoration(
                      counterText: '',
                      labelText: 'Customer name',
                      prefixIcon: Icon(Icons.person_outline),
                      hintText: 'e.g. Riya Sharma',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Customer name is required' : null,
                  ),
                  const SizedBox(height: 18),
                  _fieldLabel('Phone number'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: IndianMobile.inputFormatters,
                    decoration: InputDecoration(
                      labelText: 'Phone number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      prefixText: IndianMobile.prefix,
                      prefixStyle: AppTheme.sans(16, weight: FontWeight.w700, color: AppTheme.brown),
                      hintText: '98765 43210',
                    ),
                    validator: IndianMobile.validate,
                  ),
                  const SizedBox(height: 18),
                  _fieldLabel('Party size'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.creamShade,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEAD9C4)),
                    ),
                    child: Row(children: [
                      _CounterButton(
                        icon: Icons.remove,
                        onPressed: _partySize > 1 ? () => setState(() => _partySize--) : null,
                      ),
                      Expanded(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(
                            '$_partySize',
                            style: AppTheme.mono(30, weight: FontWeight.w800, color: AppTheme.brown),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _partySize == 1 ? 'person' : 'people',
                            style: TextStyle(
                              color: AppTheme.brownDark.withValues(alpha: 0.58),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ]),
                      ),
                      _CounterButton(
                        icon: Icons.add,
                        onPressed: _partySize < 20 ? () => setState(() => _partySize++) : null,
                      ),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Add to Queue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: AppTheme.serif(
        11,
        weight: FontWeight.w700,
        color: AppTheme.brown,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  const _CounterButton({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        foregroundColor: AppTheme.brown,
        side: const BorderSide(color: Color(0xFFEAD9C4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
