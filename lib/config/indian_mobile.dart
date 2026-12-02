import 'package:flutter/services.dart';

/// Indian phone numbers: 10 digits with +91 in front. Guests and new owners need a mobile (6–9 first);
/// a cafe contact phone may also be a landline with its area code.
/// Same rules as the server.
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

  /// Sign-in and password reset: any registered 10-digit number (older accounts may not start with 6–9).
  static String? validateAccount(String? value) {
    final digits = (value ?? '').trim();
    if (digits.isEmpty) return 'Enter your phone number';
    if (digits.length != length) return 'Enter your 10-digit phone number';
    return null;
  }

  static final RegExp _validContact = RegExp(r'^[1-9]\d{9}$');

  /// The cafe's contact phone: optional; a 10-digit mobile, or a landline with its area code.
  static String? validateContact(String? value) {
    final digits = (value ?? '').trim();
    if (digits.isEmpty) return null;
    if (!_validContact.hasMatch(digits)) return 'Enter a valid 10-digit phone number';
    return null;
  }
}
