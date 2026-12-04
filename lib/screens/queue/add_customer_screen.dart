import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../models/queue_entry.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../widgets/qe_ui.dart';
import '../widgets/queue_wait_labels.dart';
import '../widgets/shared.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

/// What the owner picked in the success dialog.
enum _AfterAdd { viewQueue, addAnother }

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  static const int _defaultPartySize = 2;

  final _formKey   = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _nameCtrl  = TextEditingController();
  int  _partySize  = _defaultPartySize;
  bool _loading    = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit({bool force = false}) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    var duplicate = false;
    QueueEntry? added;
    try {
      final result = await ref.read(apiServiceProvider).addCustomer(
        phone:          _phoneCtrl.text.trim(),
        partySize:      _partySize,
        customerName:   _nameCtrl.text.trim(),
        forceDuplicate: force,
      );
      added = QueueEntry.fromJson(result);
      // The queue screen shows the new guest as soon as it is back on screen; no need to wait here.
      unawaited(ref.read(queueProvider.notifier).reload());
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data as Map?;
      // The server answers 409 + warning "duplicate" when this phone is already in today's line.
      if (e.response?.statusCode == 409 && data?['warning'] == 'duplicate' && !force) {
        duplicate = true;
      } else {
        AppSnackBar.error(context, data?['message'] as String? ?? 'Failed to add customer.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (!mounted) return;
    if (duplicate) {
      await _confirmDuplicate();
    } else if (added != null) {
      await _showSuccess(added);
    }
  }

  Future<void> _confirmDuplicate() async {
    final addAnyway = await qeConfirm(
      context,
      title: 'Already in queue',
      message: 'This phone number is already in the active queue. Add again anyway?',
      confirmLabel: 'Add anyway',
    );
    if (addAnyway && mounted) await _submit(force: true);
  }

  Future<void> _showSuccess(QueueEntry entry) async {
    final choice = await qeShowModal<_AfterAdd>(
      context,
      dismissible: false,
      builder: (_) => _SuccessDialog(entry: entry),
    );
    if (!mounted) return;
    if (choice == _AfterAdd.viewQueue) {
      context.go('/queue');
    } else {
      _resetForm();
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _phoneCtrl.clear();
    setState(() => _partySize = _defaultPartySize);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: const QePageHeader(
        title: 'Add Customer',
        subtitle: "Add a guest to today's waiting list.",
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _NextNumberCard(),
            const SizedBox(height: 16),
            _formCard(),
          ],
        ),
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(
        shadow: const [BoxShadow(offset: Offset(0, 8), blurRadius: 24, spreadRadius: -10, color: Color(0x140F172A))],
      ),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          QeLabeledField(
            label: 'Customer Name',
            child: TextFormField(
              controller: _nameCtrl,
              style: QeInput.text,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              // Same limit as the server (the name column holds 100 characters).
              maxLength: 100,
              decoration: QeInput.decoration(hint: 'Enter customer name', icon: LucideIcons.userRound)
                  .copyWith(counterText: ''),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter the customer name.' : null,
            ),
          ),
          const SizedBox(height: 16),
          QeLabeledField(
            label: 'Mobile Number',
            child: TextFormField(
              controller: _phoneCtrl,
              style: QeInput.text,
              keyboardType: TextInputType.number,
              inputFormatters: IndianMobile.inputFormatters,
              decoration: QeInput.decoration(hint: 'Enter 10-digit mobile number', prefix: '+91'),
              validator: IndianMobile.validate,
            ),
          ),
          const SizedBox(height: 16),
          QeLabeledField(
            label: 'Party Size',
            child: QePartyStepper(
              value: _partySize,
              onChanged: (v) => setState(() => _partySize = v),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: QeButton(
                label: 'Cancel',
                variant: QeVariant.secondary,
                fullWidth: true,
                onPressed: _loading ? null : () => context.pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: QeButton(
                label: 'Add to Queue',
                icon: LucideIcons.userPlus,
                fullWidth: true,
                loading: _loading,
                onPressed: _submit,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Dark card previewing the token the next guest gets: highest number in today's list + 1.
/// The server assigns the real number on add; the number is hidden until today's list has loaded.
class _NextNumberCard extends ConsumerWidget {
  const _NextNumberCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(queueProvider).valueOrNull;
    final next = entries == null
        ? null
        : entries.fold<int>(0, (high, e) => e.queueNumber > high ? e.queueNumber : high) + 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: const [BoxShadow(offset: Offset(0, 10), blurRadius: 24, spreadRadius: -10, color: Color(0x590F172A))],
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Next Queue Number',
                style: AppTheme.sans(11.5, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.75))),
            const SizedBox(height: 2),
            SizedBox(
              height: 26,
              child: next == null
                  ? null
                  : Text('#$next', style: AppTheme.mono(26, weight: FontWeight.w800, color: AppTheme.amber).copyWith(height: 1)),
            ),
          ]),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: const Icon(LucideIcons.userPlus, size: 20, color: AppTheme.amber),
        ),
      ]),
    );
  }
}

/// "Customer Added Successfully" with the token, name, party size and wait from the server's answer.
class _SuccessDialog extends StatelessWidget {
  final QueueEntry entry;
  const _SuccessDialog({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      // Pops in with a springy scale, like the design.
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 550),
        curve: Curves.elasticOut,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(color: AppTheme.greenBg, shape: BoxShape.circle),
          child: const Icon(LucideIcons.checkCircle2, size: 32, color: AppTheme.green),
        ),
      ),
      const SizedBox(height: 14),
      Text('Customer Added Successfully',
          textAlign: TextAlign.center, style: AppTheme.serif(19, color: AppTheme.ink)),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(children: [
          _summaryRow('Queue Number',
              Text('#${entry.queueNumber}', style: AppTheme.mono(14, weight: FontWeight.w800, color: AppTheme.brown))),
          const SizedBox(height: 8),
          _summaryRow('Customer Name', _value(entry.displayName)),
          const SizedBox(height: 8),
          _summaryRow('Party Size', _value(guestsLabel(entry.partySize))),
          const SizedBox(height: 8),
          _summaryRow(
            'Estimated Wait',
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(LucideIcons.clock, size: 14, color: AppTheme.amber),
              const SizedBox(width: 4),
              _value(QueueWaitLabels.buildWaitRange(entry) ?? '—'),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      QeButton(
        label: 'View Queue',
        size: QeSize.md,
        fullWidth: true,
        onPressed: () => Navigator.of(context).pop(_AfterAdd.viewQueue),
      ),
      const SizedBox(height: 8),
      QeButton(
        label: 'Add Another Customer',
        variant: QeVariant.secondary,
        size: QeSize.md,
        fullWidth: true,
        onPressed: () => Navigator.of(context).pop(_AfterAdd.addAnother),
      ),
    ]);
  }

  Widget _value(String text) => Text(text,
      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.mono(12.5, weight: FontWeight.w700, color: AppTheme.ink));

  Widget _summaryRow(String label, Widget value) => Row(children: [
        Text(label, style: AppTheme.sans(12.5, weight: FontWeight.w500, color: AppTheme.muted)),
        const SizedBox(width: 12),
        Expanded(child: Align(alignment: Alignment.centerRight, child: value)),
      ]);
}
