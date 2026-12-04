import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../config/indian_mobile.dart';
import '../../../models/queue_entry.dart';
import '../../../providers/queue_provider.dart';
import '../../widgets/qe_ui.dart';

/// Opens the centered "Edit Customer" modal; returns the updated entry, or null when the owner closes it.
Future<QueueEntry?> showEditCustomerSheet(BuildContext context, QueueEntry entry) {
  return qeShowModal<QueueEntry>(
    context,
    maxWidth: 340,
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
    // Scrolls when the keyboard leaves little room for the card.
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const QeModalHeader(title: 'Edit Customer'),
          QeLabeledField(
            label: 'Customer Name',
            child: TextFormField(
              controller: _nameCtrl,
              style: QeInput.text,
              textCapitalization: TextCapitalization.words,
              maxLength: maxNameLength,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a valid customer name.' : null,
              decoration: QeInput.decoration(hint: 'Enter customer name', icon: LucideIcons.userRound)
                  .copyWith(counterText: ''),
            ),
          ),
          const SizedBox(height: 14),
          QeLabeledField(
            label: 'Mobile Number',
            child: TextFormField(
              controller: _phoneCtrl,
              style: QeInput.text,
              keyboardType: TextInputType.number,
              inputFormatters: IndianMobile.inputFormatters,
              onChanged: (_) => setState(() => _phoneError = null),
              validator: IndianMobile.validate,
              decoration: QeInput.decoration(
                hint: 'Enter 10-digit mobile number',
                prefix: '+91',
                errorText: _phoneError,
              ).copyWith(
                helperText: phoneChanged ? 'The tracking link will be sent to this new number.' : null,
                helperMaxLines: 2,
              ),
            ),
          ),
          const SizedBox(height: 14),
          QeLabeledField(
            label: 'Party Size',
            child: QePartyStepper(
              compact: true,
              value: _partySize,
              onChanged: (v) => setState(() => _partySize = v),
            ),
          ),
          if (_saveError != null) ...[
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(LucideIcons.triangleAlert, size: 14, color: AppTheme.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_saveError!, style: AppTheme.sans(12, weight: FontWeight.w500, color: AppTheme.red)),
              ),
            ]),
          ],
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: QeButton(
                label: 'Cancel',
                variant: QeVariant.secondary,
                size: QeSize.md,
                fullWidth: true,
                onPressed: _saving ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: QeButton(
                label: 'Save',
                size: QeSize.md,
                fullWidth: true,
                loading: _saving,
                onPressed: _save,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
