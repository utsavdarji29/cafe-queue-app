import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/app_theme.dart';
import '../../../config/indian_mobile.dart';
import '../../../models/queue_entry.dart';
import '../../../providers/queue_provider.dart';

/// Opens the "Edit details" sheet; returns the updated entry, or null when the owner closes it.
Future<QueueEntry?> showEditCustomerSheet(BuildContext context, QueueEntry entry) {
  return showModalBottomSheet<QueueEntry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => EditCustomerSheet(entry: entry),
  );
}

/// Corrects a guest's party size, name and phone. Same rules as Add Customer; token and place stay the same.
class EditCustomerSheet extends ConsumerStatefulWidget {
  const EditCustomerSheet({super.key, required this.entry});

  final QueueEntry entry;

  @override
  ConsumerState<EditCustomerSheet> createState() => _EditCustomerSheetState();
}

class _EditCustomerSheetState extends ConsumerState<EditCustomerSheet> {
  static const int minParty = 1;
  static const int maxParty = 20;
  static const int maxNameLength = 100;

  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.entry.customerName ?? '');
  late final _phoneCtrl = TextEditingController(text: IndianMobile.localDigits(widget.entry.phone));
  late int _partySize = widget.entry.partySize;
  bool _saving = false;
  String? _phoneError;
  String? _saveError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  /// Saves the changes; a phone already in today's queue is shown under the phone field.
  Future<void> _save() async {
    setState(() {
      _phoneError = null;
      _saveError = null;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final name = _nameCtrl.text.trim();
      final updated = await ref.read(queueProvider.notifier).updateCustomer(
            widget.entry.id,
            phone: _phoneCtrl.text.trim(),
            partySize: _partySize,
            customerName: name,
          );
      if (mounted) Navigator.pop(context, updated);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.response?.statusCode == 409) {
          _phoneError = "This phone is already in today's queue";
        } else {
          _saveError = 'Could not save. The guest may have been seated or changed.';
        }
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phoneChanged = _phoneCtrl.text.trim() != IndianMobile.localDigits(widget.entry.phone);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFEAD9C4), borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Text('Edit details · #${widget.entry.queueNumber}', style: AppTheme.serif(20, weight: FontWeight.w700, color: AppTheme.brownDark)),
          const SizedBox(height: 4),
          Text('Token and place in the queue stay the same.', style: AppTheme.sans(13, color: AppTheme.brownDark.withValues(alpha: 0.6))),
          const SizedBox(height: 18),
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            maxLength: maxNameLength,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Customer name is required' : null,
            decoration: const InputDecoration(labelText: 'Customer name', prefixIcon: Icon(Icons.person_outline), counterText: ''),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: IndianMobile.inputFormatters,
            onChanged: (_) => setState(() => _phoneError = null),
            validator: IndianMobile.validate,
            decoration: InputDecoration(
              prefixText: IndianMobile.prefix,
              prefixStyle: AppTheme.sans(16, weight: FontWeight.w700, color: AppTheme.brown),
              labelText: 'Phone number',
              prefixIcon: const Icon(Icons.phone_outlined),
              counterText: '',
              errorText: _phoneError,
              helperText: phoneChanged ? 'The tracking link will be sent to this new number.' : null,
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Text('Party size', style: AppTheme.sans(14, weight: FontWeight.w600, color: AppTheme.brownDark)),
            const Spacer(),
            IconButton.outlined(
              tooltip: 'Fewer people',
              onPressed: _partySize > minParty ? () => setState(() => _partySize--) : null,
              icon: const Icon(Icons.remove, size: 20),
            ),
            SizedBox(
              width: 48,
              child: Text('$_partySize', textAlign: TextAlign.center, style: AppTheme.mono(22, weight: FontWeight.w800, color: AppTheme.brown)),
            ),
            IconButton.outlined(
              tooltip: 'More people',
              onPressed: _partySize < maxParty ? () => setState(() => _partySize++) : null,
              icon: const Icon(Icons.add, size: 20),
            ),
          ]),
          if (_saveError != null) ...[
            const SizedBox(height: 10),
            Text(_saveError!, style: const TextStyle(color: AppTheme.error, fontSize: 13)),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save Changes'),
          ),
        ]),
      ),
    );
  }
}
