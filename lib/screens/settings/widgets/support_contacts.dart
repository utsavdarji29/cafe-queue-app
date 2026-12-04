import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../widgets/qe_ui.dart';
import '../../widgets/shared.dart';

/// The support contacts the server sends (phone, WhatsApp, email, hours), one row each, with a
/// copy button on every contact. Used by Settings and by Profile's Help & Support dialog.
class SupportContactList extends StatelessWidget {
  final Map<String, dynamic> support;
  const SupportContactList({super.key, required this.support});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      if (support['phone'] case final String value) _SupportRow(icon: LucideIcons.phoneCall, label: 'Phone', value: value),
      if (support['whatsapp'] case final String value)
        _SupportRow(icon: LucideIcons.messageCircle, label: 'WhatsApp', value: value),
      if (support['email'] case final String value) _SupportRow(icon: LucideIcons.mail, label: 'Email', value: value),
      if (support['hours'] case final String value)
        _SupportRow(icon: LucideIcons.clock, label: 'Hours', value: value, copy: false),
    ];
    return Column(children: [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0) const Divider(height: 1, color: Color(0xA6E6D9CA)),
        row,
      ],
    ]);
  }
}

class _SupportRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool copy;
  const _SupportRow({required this.icon, required this.label, required this.value, this.copy = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        QeIconTile(icon: icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: AppTheme.sans(10.5, weight: FontWeight.w600, color: AppTheme.muted)),
            const SizedBox(height: 1),
            Text(value, style: AppTheme.sans(13.5, weight: FontWeight.w600, color: AppTheme.ink)),
          ]),
        ),
        if (copy)
          QeIconButton(
            icon: LucideIcons.copy,
            label: 'Copy $label',
            size: 34,
            iconSize: 15,
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              AppSnackBar.success(context, '$label copied');
            },
          ),
      ]),
    );
  }
}
