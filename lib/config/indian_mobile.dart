import 'package:flutter/services.dart';

/// Guest phone numbers are Indian mobile numbers: 10 digits starting with 6–9, with +91 in front.
/// Same rule as the server, which saves them as "+91XXXXXXXXXX".
class IndianMobile {
  IndianMobile._();

  static const int length = 10;
  static const String prefix = '+91 ';

  /// Digits only, at most 10. Type into the field with these so no extra digit can be added.
  static final List<TextInputFormatter> inputFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(length),
  ];

  static final RegExp _valid = RegExp(r'^[6-9]\d{9}$');

  /// The 10 local digits of a saved number ("+91 98765 43210" → "9876543210").
  static String localDigits(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
    if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
    return digits;
  }

  /// Form validator: required and a valid 10-digit mobile number.
  static String? validate(String? value) {
    final digits = (value ?? '').trim();
    if (digits.isEmpty) return 'Phone number is required';
    if (!_valid.hasMatch(digits)) return 'Enter a valid 10-digit mobile number';
    return null;
  }
}
